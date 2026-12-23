import 'dart:async';

import 'package:packages_application/src/common/usecase/analytics_usecase.dart';
import 'package:packages_core/util.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/share.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'clock_provider.dart';

part 'incoming_shares_provider.g.dart';

/// 未処理の受信と下書きを保持する期間
const incomingShareLifetime = Duration(hours: 24);

/// 受信1件の判定
enum IncomingShareOutcome { accepted, noUrl, invalid, expired }

typedef IncomingShareReceipt = ({
  IncomingShareId id,
  IncomingShareSource source,
  IncomingShareOutcome outcome,

  /// プロセス起動後、最初の取得で得た受信
  bool cold,

  /// 画像を受け付けられなかった理由
  SharedImageFailure? imageFailure,
});

/// 作成フォームに表示中の下書き。メモリだけに持つ。
@Riverpod(keepAlive: true)
class ShownIncomingShare extends _$ShownIncomingShare {
  @override
  IncomingShareId? build() => null;

  // ignore: use_setters_to_change_properties
  void show(IncomingShareId id) => state = id;

  /// 表示を終える。下書きは保持中になる。
  void release(IncomingShareId id) {
    if (ref.mounted && state == id) {
      state = null;
    }
  }

  void clear() => state = null;
}

/// 他アプリから共有された受信の状態
///
/// 状態と遷移は `documents/adr/0001-external-share-receiving.md` を参照。
@Riverpod(keepAlive: true)
class IncomingShares extends _$IncomingShares {
  /// 合図と前面復帰が重なるため、操作は順に実行する
  Future<void> _queue = Future.value();

  /// ログアウトより前に始めた操作の結果を捨てるための世代
  int _generation = 0;

  bool _fetched = false;

  /// 作成フォームを開くまでに待った理由。プロセスが終われば直接の扱いにする。
  final _authPaths = <IncomingShareId, ShareAuthPath>{};

  @override
  IncomingShareState build() =>
      _prune(ref.watch(pendingIncomingShareStoreProvider).read());

  DateTime get _now => ref.read(clockProvider)();

  /// native の保留を取り込む
  ///
  /// 有効な最新の1件を保存してから、取得した全件を消費する。
  Future<List<IncomingShareReceipt>> sync() => _serialize(() async {
    final generation = _generation;
    // 中断で残った画像を消す
    await _cleanUp(_prune(state));
    final receiver = ref.read(incomingShareReceiverProvider);
    final List<RawIncomingShare> raws;
    try {
      raws = await receiver.fetchPending();
    } on Object catch (e) {
      _logFailure('fetch', e);
      return const [];
    }
    final cold = !_fetched;
    _fetched = true;
    if (generation != _generation) {
      return const [];
    }

    final now = _now;
    final current = _prune(state);
    final handled = {...current.handled};
    final receipts = <IncomingShareReceipt>[];
    var pending = current.pending;
    for (final raw in raws) {
      if (handled.containsKey(raw.id)) {
        continue;
      }
      // 端末の時計が進んでいても、保持期間は延ばさない
      final receivedAt = raw.receivedAt.isAfter(now) ? now : raw.receivedAt;
      var outcome = IncomingShareOutcome.expired;
      SharedImageFailure? imageFailure;
      if (!_isExpired(receivedAt, now)) {
        final extracted = extractSharedUrl(raw.text);
        final url = extracted is SharedUrlAccepted ? extracted.url : null;
        final newest =
            pending == null || !receivedAt.isBefore(pending.receivedAt);
        SharedImage? image;
        if (raw.kind == imageShareKind) {
          final path = raw.imagePath;
          if (raw.imageError != null || path == null) {
            imageFailure = raw.imageError ?? SharedImageFailure.unreadable;
          } else if (newest) {
            switch (await _importImage(raw.id, path)) {
              case SharedImageImported(image: final imported):
                image = imported;
              case SharedImageRejected(:final failure):
                imageFailure = failure;
            }
            // 取り込みの間にログアウトした場合は残さない
            if (generation != _generation) {
              await _cleanUp(state);
              return const [];
            }
          }
        }
        // 新しい受信に置き換えられる画像は取り込まないが、受け付けた扱いにする
        final superseded =
            !newest && raw.kind == imageShareKind && imageFailure == null;
        if (url != null || image != null || superseded) {
          outcome = IncomingShareOutcome.accepted;
          if (newest) {
            pending = IncomingShare(
              id: raw.id,
              receivedAt: receivedAt,
              source: raw.source,
              url: url,
              image: image,
            );
          }
        } else {
          outcome = extracted is SharedUrlInvalid
              ? IncomingShareOutcome.invalid
              : IncomingShareOutcome.noUrl;
        }
        handled[raw.id] = receivedAt;
      }
      receipts.add((
        id: raw.id,
        source: raw.source,
        outcome: outcome,
        cold: cold,
        imageFailure: imageFailure,
      ));
    }

    final next = current.copyWith(pending: pending, handled: handled);
    // 保存できなければ消費せず、次の取得でやり直す
    if (!await _save(next)) {
      return const [];
    }
    await _cleanUp(next);
    // 保存できた判定だけを、受信IDごとに1回送る
    for (final receipt in receipts) {
      if (receipt.outcome != IncomingShareOutcome.expired) {
        _trackReceived(receipt);
      }
    }
    for (final raw in raws) {
      try {
        await receiver.ack(raw.id);
      } on Object catch (e) {
        _logFailure('ack', e);
      }
    }
    return receipts;
  });

  /// 期限切れを削除して、最新の状態を返す
  Future<IncomingShareState> refresh() => _serialize(() async {
    final next = _prune(state);
    if (next != state) {
      final generation = _generation;
      if (!await _save(next) && generation == _generation) {
        state = next;
      }
      await _cleanUp(state);
    }
    return state;
  });

  /// 作成フォームに設定する受信。期限切れや削除済みならnull。
  IncomingShare? find(IncomingShareId id) {
    final current = _prune(state);
    for (final share in [current.pending, current.draft]) {
      if (share?.id == id) {
        return share;
      }
    }
    return null;
  }

  /// 取り込んだ画像の場所
  String? imagePathOf(IncomingShare share) {
    final image = share.image;
    return image == null
        ? null
        : ref.read(sharedImageStoreProvider).pathOf(share.id, image);
  }

  /// 認証・登録やグループの選択を待ってから開くことを記録する
  ///
  /// 両方の場合は、認証・登録の待ちを優先する。
  void noteWaited(IncomingShareId id, ShareAuthPath path) {
    if (path == ShareAuthPath.afterAuth) {
      _authPaths[id] = path;
    } else {
      _authPaths.putIfAbsent(id, () => path);
    }
  }

  /// URLを設定した作成フォームを表示したので、下書きにする
  Future<void> handOver(IncomingShareId id) {
    ref.read(shownIncomingShareProvider.notifier).show(id);
    return _serialize(() async {
      final current = _prune(state);
      final pending = current.pending;
      if (pending != null && pending.id == id) {
        final generation = _generation;
        // 保存できなければ未消費のまま残す
        final saved = await _save(
          current.copyWith(pending: null, draft: pending),
        );
        // 下書きへの移行が、初めて表示したことの印になる
        if (saved && generation == _generation) {
          trackEvent(
            ref,
            ShareDraftShown(
              inputSource: _inputSource(pending.source),
              authPath: _authPaths.remove(id) ?? ShareAuthPath.direct,
            ),
          );
        }
        await _cleanUp(state);
      }
    });
  }

  /// 保存が完了した受信を削除する
  Future<void> complete(IncomingShareId id) => discard(id);

  /// 受信を破棄する
  Future<void> discard(IncomingShareId id) {
    ref.read(shownIncomingShareProvider.notifier).release(id);
    return _serialize(() async {
      final current = _prune(state);
      final next = current.copyWith(
        pending: current.pending?.id == id ? null : current.pending,
        draft: current.draft?.id == id ? null : current.draft,
      );
      final generation = _generation;
      if (!await _save(next) && generation == _generation) {
        // 保存できなくても、起動中は改めて開かない
        state = next;
      }
      await _cleanUp(state);
    });
  }

  /// ログアウトで、端末と native の受信をすべて削除する
  ///
  /// 失敗してもログアウトは続ける。
  Future<void> clearAll() async {
    // native の応答を待つ取得があっても、順番を待たずに削除する
    _generation++;
    _authPaths.clear();
    ref.read(shownIncomingShareProvider.notifier).clear();
    // 保存を待つ間の操作が、古い状態を引き継がないように先に消す
    state = const IncomingShareState();
    await _save(const IncomingShareState());
    await _cleanUp(const IncomingShareState());
    try {
      await ref.read(incomingShareReceiverProvider).clear();
    } on Object catch (e) {
      _logFailure('clear', e);
    }
  }

  void _trackReceived(IncomingShareReceipt receipt) => trackEvent(
    ref,
    IncomingShareReceived(
      inputSource: _inputSource(receipt.source),
      result: switch (receipt.outcome) {
        IncomingShareOutcome.accepted => ShareReceiveResult.accepted,
        IncomingShareOutcome.noUrl => ShareReceiveResult.noUrl,
        // 期限切れは呼び出し側で除く
        IncomingShareOutcome.invalid ||
        IncomingShareOutcome.expired => ShareReceiveResult.invalid,
      },
      launch: receipt.cold ? ShareLaunch.cold : ShareLaunch.warm,
    ),
  );

  ShareInputSource _inputSource(IncomingShareSource source) => switch (source) {
    IncomingShareSource.androidSend => ShareInputSource.androidSend,
    IncomingShareSource.iosShareExtension => ShareInputSource.iosShareExtension,
  };

  Future<SharedImageImport> _importImage(
    IncomingShareId id,
    String path,
  ) async {
    try {
      return await ref.read(sharedImageStoreProvider).import(id, path);
    } on Object catch (e) {
      _logFailure('import', e);
      return const SharedImageRejected(SharedImageFailure.unreadable);
    }
  }

  /// 受信にも表示中のフォームにも使っていない画像を消す
  Future<void> _cleanUp(IncomingShareState current) async {
    try {
      await ref.read(sharedImageStoreProvider).retain({
        ?current.pending?.id,
        ?current.draft?.id,
        ?ref.read(shownIncomingShareProvider),
      });
    } on Object catch (e) {
      _logFailure('cleanup', e);
    }
  }

  Future<bool> _save(IncomingShareState next) async {
    final generation = _generation;
    try {
      await ref.read(pendingIncomingShareStoreProvider).write(next);
    } on Object catch (e) {
      _logFailure('write', e);
      return false;
    }
    // 保存を待つ間に削除した場合は、古い状態に戻さない
    if (generation == _generation) {
      state = next;
    }
    return true;
  }

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// 例外の内容には共有されたテキストが含まれ得るため、種類だけを残す
  void _logFailure(String operation, Object error) =>
      logger.w('Incoming share $operation failed: ${error.runtimeType}');

  bool _isExpired(DateTime receivedAt, DateTime now) =>
      now.difference(receivedAt) > incomingShareLifetime;

  IncomingShareState _prune(IncomingShareState value) {
    final now = _now;
    IncomingShare? keep(IncomingShare? share) {
      if (share == null || _isExpired(share.receivedAt, now)) {
        return null;
      }
      return share.receivedAt.isAfter(now)
          ? share.copyWith(receivedAt: now)
          : share;
    }

    return IncomingShareState(
      pending: keep(value.pending),
      draft: keep(value.draft),
      handled: {
        for (final MapEntry(:key, value: receivedAt) in value.handled.entries)
          if (!_isExpired(receivedAt, now))
            key: receivedAt.isAfter(now) ? now : receivedAt,
      },
    );
  }
}
