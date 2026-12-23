import 'dart:async';

import 'package:packages_application/src/item/usecase/url_metadata_usecase.dart';
import 'package:packages_domain/item.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'url_metadata_fetch_provider.g.dart';

/// 1つのURLの取得状況
sealed class UrlMetadataState {
  const UrlMetadataState();
}

final class UrlMetadataIdle extends UrlMetadataState {
  const UrlMetadataIdle();
}

final class UrlMetadataLoading extends UrlMetadataState {
  const UrlMetadataLoading();
}

final class UrlMetadataLoaded extends UrlMetadataState {
  const UrlMetadataLoaded(this.metadata);

  final UrlMetadata metadata;
}

final class UrlMetadataFailed extends UrlMetadataState {
  const UrlMetadataFailed(this.failure);

  final UrlMetadataFailure failure;
}

/// URLごとの商品ページの取得。使わなくなったら通信を中断する。
@riverpod
class UrlMetadataFetch extends _$UrlMetadataFetch {
  Completer<void>? _abort;

  @override
  UrlMetadataState build(String url) {
    ref.onDispose(_cancel);
    return const UrlMetadataIdle();
  }

  /// まだ取得していなければ取得する
  Future<void> fetch() async {
    if (state is UrlMetadataIdle) {
      await _run();
    }
  }

  /// 失敗した取得をやり直す
  Future<void> retry() async {
    if (state is UrlMetadataFailed) {
      await _run();
    }
  }

  Future<void> _run() async {
    _cancel();
    final abort = _abort = Completer<void>();
    state = const UrlMetadataLoading();
    final result = await ref
        .read(urlMetadataUsecaseProvider)
        .fetch(Uri.parse(url), abortTrigger: abort.future);
    // 破棄や取得し直しの後に届いた結果は捨てる
    if (!ref.mounted || _abort != abort) {
      return;
    }
    state = switch (result) {
      UrlMetadataSuccess(:final metadata) => UrlMetadataLoaded(metadata),
      UrlMetadataError(:final failure) => UrlMetadataFailed(failure),
    };
  }

  void _cancel() {
    final abort = _abort;
    _abort = null;
    if (abort != null && !abort.isCompleted) {
      abort.complete();
    }
  }
}
