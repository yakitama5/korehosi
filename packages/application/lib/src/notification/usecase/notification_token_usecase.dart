import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:packages_application/src/user/state/auth_status_provider.dart';
import 'package:packages_core/util.dart';
import 'package:packages_domain/notification.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notification_token_usecase.g.dart';

/// 通信できない時に、ログイン・ログアウトを待たせる上限
const notificationTokenTimeout = Duration(seconds: 3);

@Riverpod(keepAlive: true)
NotificationTokenUsecase notificationTokenUsecase(Ref ref) =>
    NotificationTokenUsecase(ref);

/// 端末の通知トークンに関するユースケース
///
/// ログアウト後はRulesによりトークンの登録を削除できず、通信できない間は
/// 削除も届かない。そのため登録の削除に加えて端末のトークン自体を無効にする。
/// 無効化が終わるまで(ログイン中は新しいトークンの登録が成功するまで)は、
/// 未完了として端末に記録して、起動時と前面復帰時にやり直す。
class NotificationTokenUsecase {
  NotificationTokenUsecase(this.ref);

  final Ref ref;

  /// 実行中の無効化。通信できない間は終わらないことがある
  Future<bool>? _invalidation;

  /// 実行中のやり直し。重ねて実行すると、登録中のトークンを無効にしてしまう
  Future<void>? _retry;

  /// ログアウトのたびに増える。以前のやり直しに未完了の記録を消させない
  int _generation = 0;

  UserSessionRepository get _session => ref.read(userSessionRepositoryProvider);

  /// ログイン中のユーザーにトークンを登録する
  Future<void> register({required UserId userId}) async {
    if (_session.fetchTokenReleasePending()) {
      // 前のユーザーのトークンを引き継がないよう、無効化を終えてから登録する
      await retryRelease().timeout(notificationTokenTimeout, onTimeout: () {});
      return;
    }
    await _register(userId);
  }

  /// 起動時と前面復帰時に、終わっていない処理のやり直しと登録の確認を行う
  ///
  /// 通知の許可は求めない。
  Future<void> refresh() async {
    try {
      final auth = await ref.read(authStatusProvider.future);
      // Webはトークンの取得で許可を求めるため、登録の確認をしない
      if (auth == null || kIsWeb) {
        await retryRelease();
      } else {
        await register(userId: auth.userId);
      }
    } on Object catch (e) {
      logger.w('Refresh notification token failed: ${e.runtimeType}');
    }
  }

  /// ログアウトの前に、この端末のトークンの登録だけを削除する
  ///
  /// 失敗してもログアウトは妨げない。
  Future<void> unregister({required UserId? userId}) async {
    _abandonRetry();
    final generation = _generation;

    Future<void> remove() async {
      // 途中でアプリが終了しても、後で無効にできるようにする
      await _session.updateTokenReleasePending(pending: true);
      if (userId == null) {
        return;
      }

      final token =
          _session.fetchRegisteredToken(userId: userId) ??
          await ref.read(messagingServiceProvider).getToken();
      // 時間切れの後に遅れて取得できた場合、再ログイン後の登録を消さない
      if (generation != _generation) {
        return;
      }
      if (token != null) {
        await ref
            .read(notificationTokenRepositoryProvider)
            .remove(userId: userId, token: token);
      }
    }

    try {
      // トークンの取得と削除を合わせて、この時間まで待つ
      await remove().timeout(notificationTokenTimeout);
    } on Object catch (e) {
      logger.w('Unregister notification token failed: ${e.runtimeType}');
    }
  }

  /// ログアウト・退会の後に、端末のトークンを無効にする
  ///
  /// 無効化の完了は待たない。
  Future<void> release({required UserId? userId}) async {
    _abandonRetry();
    try {
      await _session.updateTokenReleasePending(pending: true);
      if (userId != null) {
        await _session.removeTokenTimestamp(userId: userId);
      }
    } on Object catch (e) {
      logger.w('Release notification token failed: ${e.runtimeType}');
    }
    unawaited(_invalidate());
  }

  /// 終わっていない無効化があればやり直し、ログイン中なら登録し直す
  Future<void> retryRelease() {
    final running = _retry;
    if (running != null) {
      return running;
    }

    late final Future<void> retry;
    retry = _retryRelease().whenComplete(() {
      if (identical(_retry, retry)) {
        _retry = null;
      }
    });
    return _retry = retry;
  }

  void _abandonRetry() {
    _generation++;
    _retry = null;
  }

  Future<void> _retryRelease() async {
    final generation = _generation;
    try {
      if (!_session.fetchTokenReleasePending() || !await _invalidate()) {
        return;
      }
      final auth = await ref.read(authStatusProvider.future);
      // 登録できるまで記録を残し、途中で終了しても次の機会にやり直す
      if (auth != null &&
          await _register(auth.userId) &&
          generation == _generation) {
        await _session.updateTokenReleasePending(pending: false);
      }
    } on Object catch (e) {
      logger.w('Retry notification token failed: ${e.runtimeType}');
    }
  }

  Future<bool> _invalidate() => _invalidation ??= _deleteToken().whenComplete(
    () => _invalidation = null,
  );

  Future<bool> _deleteToken() async {
    try {
      await ref.read(messagingServiceProvider).deleteToken();
      // ログイン中は、登録し直すまで未完了のままにする
      if (await ref.read(authStatusProvider.future) == null) {
        await _session.updateTokenReleasePending(pending: false);
      }
      return true;
    } on Object catch (e) {
      logger.w('Invalidate notification token failed: ${e.runtimeType}');
      return false;
    }
  }

  /// トークンが登録されていればtrue。取得できない場合はfalse
  Future<bool> _register(UserId userId) async {
    // トークンを取得する
    final token = await ref.read(messagingServiceProvider).getToken();
    if (token == null) {
      return false;
    }

    // 同じトークンは、前回の登録から30日経過している場合のみ処理する
    final tokenTimestamp = _session.fetchTokenTimestamp(
      userId: userId,
      token: token,
    );
    final now = DateTime.now();
    if (tokenTimestamp != null &&
        now.add(const Duration(days: -30)).isBefore(tokenTimestamp)) {
      return true;
    }

    // トークンが存在しなければ追加、存在すればタイムスタンプを更新する
    await ref
        .read(notificationTokenRepositoryProvider)
        .set(userId: userId, token: token);

    // ローカル上にタイムスタンプを設定
    await _session.updateTokenTimestamp(
      userId: userId,
      token: token,
      dateTime: now,
    );
    return true;
  }
}
