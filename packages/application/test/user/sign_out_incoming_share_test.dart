import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/common.dart';
import 'package:packages_application/share.dart';
import 'package:packages_application/user.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';
import 'package:version/version.dart';

void main() {
  for (final storeFails in [false, true]) {
    test('signs out and clears shares (store fails: $storeFails)', () async {
      final store = _FakeStore(fail: storeFails);
      final receiver = _FakeReceiver();
      final users = _FakeUserRepository();
      final session = _FakeSessionRepository();
      final container = ProviderContainer(
        overrides: [
          incomingShareReceiverProvider.overrideWithValue(receiver),
          pendingIncomingShareStoreProvider.overrideWithValue(store),
          userRepositoryProvider.overrideWithValue(users),
          userSessionRepositoryProvider.overrideWithValue(session),
          appBuildConfigProvider.overrideWithValue(_config),
        ],
      );
      addTearDown(container.dispose);

      await container.read(userUsecaseProvider).signOut();

      expect(users.signedOut, isTrue);
      expect(session.removed, isTrue);
      expect(receiver.cleared, isTrue);
      expect(container.read(incomingSharesProvider).pending, isNull);
    });
  }
}

final _config = AppBuildConfig(
  appName: 'test',
  packageName: 'test',
  version: Version(1, 0, 0),
  buildNumber: '1',
  buildSignature: '',
  flavor: Flavor.dev,
);

class _FakeStore implements PendingIncomingShareStore {
  _FakeStore({required this.fail});

  final bool fail;

  @override
  IncomingShareState read() => IncomingShareState(
    pending: IncomingShare(
      id: IncomingShareId('a'),
      receivedAt: DateTime.now(),
      source: IncomingShareSource.androidSend,
      url: Uri.parse('https://example.com'),
    ),
  );

  @override
  Future<void> write(IncomingShareState state) async {
    if (fail) {
      throw StateError('write');
    }
  }
}

class _FakeReceiver implements IncomingShareReceiver {
  bool cleared = false;

  @override
  Stream<void> get arrivals => const Stream.empty();

  @override
  Future<List<RawIncomingShare>> fetchPending() async => const [];

  @override
  Future<void> ack(IncomingShareId id) async {}

  @override
  Future<void> clear() async => cleared = true;
}

class _FakeUserRepository implements UserRepository {
  bool signedOut = false;

  @override
  Future<void> signOut() async => signedOut = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSessionRepository implements UserSessionRepository {
  bool removed = false;

  @override
  Future<void> removeCurrentGroupId() async => removed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
