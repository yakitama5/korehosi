import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/common.dart';
import 'package:packages_application/notification.dart';
import 'package:packages_application/share.dart';
import 'package:packages_application/user.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/notification.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';
import 'package:version/version.dart';

final _a = UserId('a');
final _b = UserId('b');

void main() {
  /// 実際の時間を待たずに、通信待ちの上限まで進める
  ///
  /// [body]は`pump`の最中に動くため、検証には`expectSync`を使う。
  void run(
    String description,
    Future<void> Function(_Device device, DateTime Function() now) body,
  ) => testWidgets(description, (tester) async {
    final device = _Device();
    addTearDown(device.container.dispose);
    var done = false;
    final result = body(
      device,
      tester.binding.clock.now,
    ).whenComplete(() => done = true);
    await tester.pump(const Duration(minutes: 1));
    expect(done, isTrue);
    await result;
  });

  run('removes only the token of this device on sign-out', (device, now) async {
    device.registered[_a] = {'tablet'};
    await device.signIn(_a);
    expectSync(device.registered[_a], {'tablet', 'token1'});

    await device.signOut();
    await pumpEventQueue();

    expectSync(device.registered[_a], {'tablet'});
    expectSync(device.signedInOnRemoval, _a);
    expectSync(device.session.records, isEmpty);
    expectSync(device.session.pending, isFalse);
    expectSync(device.deliveredTokens(_a), isEmpty);
  });

  run('removes a token registered by a version without a record', (
    device,
    now,
  ) async {
    device
      ..registered[_a] = {'token1'}
      ..authenticate(_a);

    await device.signOut();

    expectSync(device.registered[_a], isEmpty);
  });

  run('registers a new token for the next user', (device, now) async {
    await device.signIn(_a);
    await device.signOut();
    await device.signIn(_b);

    expectSync(device.registered[_a], isEmpty);
    expectSync(device.registered[_b], {'token2'});
  });

  run('registers again when the same user returns within 30 days', (
    device,
    now,
  ) async {
    await device.signIn(_a);
    await device.signOut();
    await device.signIn(_a);

    expectSync(device.registered[_a], {'token2'});
  });

  for (final hangs in [true, false]) {
    run('signs out offline and invalidates later (hangs: $hangs)', (
      device,
      now,
    ) async {
      await device.signIn(_a);
      device
        ..online = false
        ..hangs = hangs;

      final watch = now();
      await device.signOut();

      expectSync(device.auth, isNull);
      expectSync(
        now().difference(watch),
        lessThanOrEqualTo(notificationTokenTimeout),
      );
      expectSync(device.session.pending, isTrue);
      expectSync(device.deliveredTokens(_a), {'token1'});

      // 通信が戻り、起動または前面復帰でやり直す
      device.reconnect();
      await device.usecase.retryRelease();

      expectSync(device.session.pending, isFalse);
      expectSync(device.deliveredTokens(_a), isEmpty);
    });
  }

  run('does not hand the old token over to the next user', (device, now) async {
    await device.signIn(_a);
    device
      ..online = false
      ..hangs = true;
    await device.signOut();

    // 無効化が終わらない間は登録しない。ログインは待たせ続けない
    await device.signIn(_b);
    expectSync(device.registered[_b] ?? {}, isEmpty);

    device.reconnect();
    await pumpEventQueue();

    expectSync(device.registered[_b], {'token2'});
    expectSync(device.deliveredTokens(_a), isEmpty);
    expectSync(device.session.pending, isFalse);
  });

  run('registers on the next retry when invalidating failed', (
    device,
    now,
  ) async {
    await device.signIn(_a);
    device.online = false;
    await device.signOut();
    await device.signIn(_b);
    expectSync(device.registered[_b] ?? {}, isEmpty);
    expectSync(device.session.pending, isTrue);

    device.online = true;
    await device.usecase.retryRelease();

    expectSync(device.registered[_b], {'token2'});
  });

  run('retries when only the registration failed', (device, now) async {
    await device.signIn(_a);
    device.session.pending = true;
    device.failsToWrite = true;
    await device.usecase.retryRelease();
    expectSync(device.session.pending, isTrue);

    device.failsToWrite = false;
    await device.usecase.retryRelease();
    expectSync(device.session.pending, isFalse);
    expectSync(device.registered[_a], contains(device.current));
  });

  // 登録し直しの応答を待つ間にアプリが終了し、起動し直す
  run('registers after restarting before the registration finished', (
    device,
    now,
  ) async {
    await device.signIn(_a);
    device.online = false;
    await device.signOut();
    await device.signIn(_b);

    // 無効化は成功するが、登録の応答が返らない
    device
      ..online = true
      ..writeHangs = true;
    unawaited(device.usecase.retryRelease());
    await pumpEventQueue();
    expectSync(device.registered[_b] ?? {}, isEmpty);
    expectSync(device.session.pending, isTrue);

    device
      ..writeHangs = false
      ..container.invalidate(notificationTokenUsecaseProvider);
    await device.usecase.refresh();

    expectSync(device.deliveredTokens(_b), {device.current});
    expectSync(device.session.pending, isFalse);
  });

  run('registers later when the token was not available', (device, now) async {
    await device.signIn(_a);
    device.online = false;
    await device.signOut();
    await device.signIn(_b);

    device
      ..online = true
      ..tokenUnavailable = true;
    await device.usecase.retryRelease();
    expectSync(device.registered[_b] ?? {}, isEmpty);
    expectSync(device.session.pending, isTrue);

    device.tokenUnavailable = false;
    await device.usecase.refresh();

    expectSync(device.deliveredTokens(_b), {device.current});
    expectSync(device.session.pending, isFalse);
  });

  run('registers an unrecorded token on refresh', (device, now) async {
    device.authenticate(_a);

    await device.usecase.refresh();
    await device.usecase.refresh();

    expectSync(device.registered[_a], {'token1'});
    expectSync(device.writes, 1);
  });

  run('registers again when signing out fails', (device, now) async {
    await device.signIn(_a);
    device.failsToSignOut = true;

    Object? error;
    try {
      await device.signOut();
    } on Object catch (e) {
      error = e;
    }
    await pumpEventQueue();

    expectSync(error.toString(), contains('sign-out'));
    expectSync(device.deliveredTokens(_a), {device.current});
    expectSync(device.session.pending, isFalse);
  });

  run('records the release before removing the registration', (
    device,
    now,
  ) async {
    await device.signIn(_a);
    device
      ..online = false
      ..hangs = true;

    // 削除の応答を待つ間にアプリが終了しても、記録は残る
    final result = device.usecase.unregister(userId: _a);
    await pumpEventQueue();

    expectSync(device.session.pending, isTrue);
    await result;
  });

  run('does not wait for a token that never comes', (device, now) async {
    device
      ..authenticate(_a)
      ..tokenGate = Completer();

    final watch = now();
    await device.signOut();

    expectSync(device.auth, isNull);
    expectSync(
      now().difference(watch),
      lessThanOrEqualTo(notificationTokenTimeout),
    );
  });

  run('keeps the new registration when a late token arrives', (
    device,
    now,
  ) async {
    final gate = Completer<void>();
    device
      ..authenticate(_a)
      ..tokenGate = gate;
    await device.signOut();

    device.tokenGate = null;
    await device.signIn(_a);
    gate.complete();
    await pumpEventQueue();

    expectSync(device.deliveredTokens(_a), {device.current});
  });

  run('waits at most the limit in total on sign-out', (device, now) async {
    device
      ..authenticate(_a)
      ..tokenDelay = const Duration(seconds: 2)
      ..online = false
      ..hangs = true;

    final watch = now();
    await device.signOut();

    expectSync(
      now().difference(watch),
      lessThanOrEqualTo(notificationTokenTimeout),
    );
  });

  run('invalidates the token after the account is deleted', (
    device,
    now,
  ) async {
    await device.signIn(_a);

    await device.container.read(userUsecaseProvider).delete();
    await pumpEventQueue();

    expectSync(device.deliveredTokens(_a), isEmpty);
    expectSync(device.session.records, isEmpty);
  });

  run('does nothing on a retry when nothing is pending', (device, now) async {
    await device.signIn(_a);
    await device.usecase.retryRelease();

    expectSync(device.current, 'token1');
    expectSync(device.writes, 1);
  });

  run('registers the same token again only after 30 days', (device, now) async {
    await device.signIn(_a);
    await device.usecase.register(userId: _a);
    expectSync(device.writes, 1);

    final record = device.session.records[_a]!;
    device.session.records[_a] = (
      token: record.token,
      at: DateTime.now().subtract(const Duration(days: 31)),
    );
    await device.usecase.register(userId: _a);
    expectSync(device.writes, 2);
  });

  run('registers a replaced token without waiting 30 days', (
    device,
    now,
  ) async {
    await device.signIn(_a);
    device.current = 'replaced';
    await device.usecase.register(userId: _a);

    expectSync(device.registered[_a], contains('replaced'));
  });
}

/// 通知の送信側も含めた、1台の端末
class _Device {
  _Device() {
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        messagingServiceProvider.overrideWithValue(_Messaging(this)),
        notificationTokenRepositoryProvider.overrideWithValue(_Tokens(this)),
        userSessionRepositoryProvider.overrideWithValue(session),
        userRepositoryProvider.overrideWithValue(_Users(this)),
        incomingShareReceiverProvider.overrideWithValue(_Receiver()),
        pendingIncomingShareStoreProvider.overrideWithValue(_Store()),
        authStatusProvider.overrideWith((ref) => _authStatus()),
        appBuildConfigProvider.overrideWithValue(
          AppBuildConfig(
            appName: 'test',
            packageName: 'test',
            version: Version(1, 0, 0),
            buildNumber: '1',
            buildSignature: '',
            flavor: Flavor.dev,
          ),
        ),
      ],
    );
    // アプリでは画面が監視している
    container
      ..listen(authStatusProvider, (_, _) {})
      ..listen(loadingProvider, (_, _) {});
  }

  late final ProviderContainer container;
  final session = _Session();
  final _authChanges = StreamController<UserId?>.broadcast(sync: true);
  UserId? auth;

  bool online = true;

  /// 通信できない時に、失敗ではなく応答待ちが続く
  bool hangs = false;
  bool failsToWrite = false;
  bool writeHangs = false;
  bool failsToSignOut = false;
  bool tokenUnavailable = false;
  Duration tokenDelay = Duration.zero;
  Completer<void>? tokenGate;
  Completer<void> _connected = Completer();

  int _count = 1;
  String current = 'token1';
  final invalidated = <String>{};
  final registered = <UserId, Set<String>>{};
  int writes = 0;
  UserId? signedInOnRemoval;

  NotificationTokenUsecase get usecase =>
      container.read(notificationTokenUsecaseProvider);

  /// 送信すると、この端末に届くトークン
  Set<String> deliveredTokens(UserId userId) => {
    if (!invalidated.contains(current)) current,
  }.intersection(registered[userId] ?? {});

  void authenticate(UserId? userId) {
    auth = userId;
    _authChanges.add(userId);
  }

  Future<void> signIn(UserId userId) async {
    authenticate(userId);
    await pumpEventQueue();
    await usecase.register(userId: userId);
  }

  Future<void> signOut() async {
    await pumpEventQueue();
    await container.read(userUsecaseProvider).signOut();
  }

  void reconnect() {
    online = true;
    _connected.complete();
    _connected = Completer();
  }

  Future<void> connect() async {
    if (online) {
      return;
    }
    if (!hangs) {
      throw Exception('offline');
    }
    await _connected.future;
  }

  void replaceToken() {
    invalidated.add(current);
    current = 'token${++_count}';
  }

  Stream<AuthStatus?> _authStatus() => Stream.multi((controller) {
    void add(UserId? id) => controller.add(
      id == null
          ? null
          : AuthStatus(
              userId: id,
              linkedGoogle: false,
              linkedApple: false,
              isAnonymous: false,
            ),
    );
    add(auth);
    final subscription = _authChanges.stream.listen(add);
    controller.onCancel = subscription.cancel;
  });
}

class _Messaging implements MessagingService {
  _Messaging(this.device);

  final _Device device;

  @override
  Future<String?> getToken() async {
    await device.tokenGate?.future;
    if (device.tokenDelay > Duration.zero) {
      await Future<void>.delayed(device.tokenDelay);
    }
    return device.tokenUnavailable ? null : device.current;
  }

  @override
  Future<void> deleteToken() async {
    await device.connect();
    device.replaceToken();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Rulesと同じく、本人としてログインしている間だけ書き込める
class _Tokens implements NotificationTokenRepository {
  _Tokens(this.device);

  final _Device device;

  Future<void> _authorize(UserId userId) async {
    await device.connect();
    if (device.failsToWrite || device.auth != userId) {
      throw Exception('permission-denied');
    }
  }

  @override
  Future<void> set({required UserId userId, required String token}) async {
    if (device.writeHangs) {
      await Completer<void>().future;
    }
    await _authorize(userId);
    device.writes++;
    device.registered.putIfAbsent(userId, () => {}).add(token);
  }

  @override
  Future<void> remove({required UserId userId, required String token}) async {
    await _authorize(userId);
    device.signedInOnRemoval = device.auth;
    device.registered[userId]?.remove(token);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Session implements UserSessionRepository {
  final records = <UserId, ({String token, DateTime at})>{};
  bool pending = false;

  @override
  String? fetchRegisteredToken({required UserId userId}) =>
      records[userId]?.token;

  @override
  DateTime? fetchTokenTimestamp({
    required UserId userId,
    required String token,
  }) => records[userId]?.token == token ? records[userId]?.at : null;

  @override
  Future<void> updateTokenTimestamp({
    required UserId userId,
    required String token,
    required DateTime dateTime,
  }) async => records[userId] = (token: token, at: dateTime);

  @override
  Future<void> removeTokenTimestamp({required UserId userId}) async =>
      records.remove(userId);

  @override
  bool fetchTokenReleasePending() => pending;

  @override
  Future<void> updateTokenReleasePending({required bool pending}) async =>
      this.pending = pending;

  @override
  Future<void> removeCurrentGroupId() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Users implements UserRepository {
  _Users(this.device);

  final _Device device;

  @override
  Future<void> signOut() async {
    if (device.failsToSignOut) {
      throw Exception('sign-out');
    }
    device.authenticate(null);
  }

  @override
  Stream<User?> fetch({required UserId userId}) => Stream.value(
    User(
      id: userId,
      ageGroup: AgeGroup.adult,
      joinGroupIds: const [],
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
  );

  @override
  Future<void> delete({required UserId userId}) async =>
      device.authenticate(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Receiver implements IncomingShareReceiver {
  @override
  Stream<void> get arrivals => const Stream.empty();

  @override
  Future<void> clear() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Store implements PendingIncomingShareStore {
  @override
  IncomingShareState read() => const IncomingShareState();

  @override
  Future<void> write(IncomingShareState state) async {}
}
