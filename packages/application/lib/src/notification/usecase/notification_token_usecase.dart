import 'dart:async';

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
/// 削除も届かない。そのため登録の削除に加えて端末のトークン自体を無効にし、
/// 終わるまでは未完了として端末に記録して、起動時と前面復帰時にやり直す。
class NotificationTokenUsecase {
  NotificationTokenUsecase(this.ref);

  final Ref ref;

  /// 実行中の無効化。通信できない間は終わらないことがある
  Future<bool>? _invalidation;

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

  /// ログアウトの前に、この端末のトークンの登録だけを削除する
  ///
  /// 失敗してもログアウトは妨げない。
  Future<void> unregister({required UserId? userId}) async {
    try {
      // 途中でアプリが終了しても、後で無効にできるようにする
      await _session.updateTokenReleasePending(pending: true);
      if (userId == null) {
        return;
      }

      final token =
          _session.fetchRegisteredToken(userId: userId) ??
          await ref
              .read(messagingServiceProvider)
              .getToken()
              .timeout(notificationTokenTimeout);
      if (token != null) {
        await ref
            .read(notificationTokenRepositoryProvider)
            .remove(userId: userId, token: token)
            .timeout(notificationTokenTimeout);
      }
    } on Object catch (e) {
      logger.w('Unregister notification token failed: ${e.runtimeType}');
    }
  }

  /// ログアウト・退会の後に、端末のトークンを無効にする
  ///
  /// 無効化の完了は待たない。
  Future<void> release({required UserId? userId}) async {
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
  Future<void> retryRelease() async {
    try {
      if (!_session.fetchTokenReleasePending() || !await _invalidate()) {
        return;
      }
      final auth = await ref.read(authStatusProvider.future);
      if (auth == null) {
        return;
      }
      try {
        await _register(auth.userId);
      } on Object {
        // 登録されないままにならないよう、次の機会にやり直す
        await _session.updateTokenReleasePending(pending: true);
        rethrow;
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
      await _session.updateTokenReleasePending(pending: false);
      return true;
    } on Object catch (e) {
      logger.w('Invalidate notification token failed: ${e.runtimeType}');
      return false;
    }
  }

  Future<void> _register(UserId userId) async {
    // トークンを取得する
    final token = await ref.read(messagingServiceProvider).getToken();
    if (token == null) {
      return;
    }

    // 同じトークンは、前回の登録から30日経過している場合のみ処理する
    final tokenTimestamp = _session.fetchTokenTimestamp(
      userId: userId,
      token: token,
    );
    final now = DateTime.now();
    if (tokenTimestamp != null &&
        now.add(const Duration(days: -30)).isBefore(tokenTimestamp)) {
      return;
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
  }
}
