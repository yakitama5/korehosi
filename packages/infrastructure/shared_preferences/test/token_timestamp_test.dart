import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_shared_preferences/common.dart';
import 'package:infrastructure_shared_preferences/user.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _userId = UserId('user');
final _otherId = UserId('other');

void main() {
  late SharedPreferences preferences;
  late ProviderContainer container;

  UserSessionRepository target() =>
      container.read(userSessionRepositoryProvider);

  Future<void> start([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    preferences = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        userSessionRepositoryProvider.overrideWith(
          SharedPreferenceUserSessionRepository.new,
        ),
      ],
    );
    addTearDown(container.dispose);
  }

  test('saves, loads and removes the timestamp with one key', () async {
    await start();
    await target().setCurrentGroupId(groupId: GroupId('group'));

    await target().updateTokenTimestamp(
      userId: _userId,
      token: 'a:b_c-d',
      dateTime: DateTime(2026, 1, 2, 3),
    );

    expect(preferences.getKeys(), {
      'current_group_id',
      'fcm_token_timestamp_user',
    });
    expect(
      target().fetchTokenTimestamp(userId: _userId, token: 'a:b_c-d'),
      DateTime(2026, 1, 2),
    );
    expect(target().fetchRegisteredToken(userId: _userId), 'a:b_c-d');
    expect(target().fetchRegisteredToken(userId: _otherId), isNull);

    await target().removeTokenTimestamp(userId: _userId);

    expect(target().fetchRegisteredToken(userId: _userId), isNull);
    expect(preferences.getKeys(), {'current_group_id'});
    expect(target().fetchCurrentGroupId(), GroupId('group'));
  });

  test('treats another token as not registered', () async {
    await start();
    await target().updateTokenTimestamp(
      userId: _userId,
      token: 'old',
      dateTime: DateTime(2026),
    );

    expect(target().fetchTokenTimestamp(userId: _userId, token: 'new'), isNull);
  });

  for (final broken in ['', '2026-01-02', 'x token']) {
    test('treats a broken value "$broken" as not recorded', () async {
      await start({'fcm_token_timestamp_user': broken});

      expect(target().fetchRegisteredToken(userId: _userId), isNull);
      expect(
        target().fetchTokenTimestamp(userId: _userId, token: 'token'),
        isNull,
      );
    });
  }

  test('keeps the pending release until it is cleared', () async {
    await start();
    expect(target().fetchTokenReleasePending(), isFalse);

    await target().updateTokenReleasePending(pending: true);
    expect(target().fetchTokenReleasePending(), isTrue);

    await target().updateTokenReleasePending(pending: false);
    expect(target().fetchTokenReleasePending(), isFalse);
  });
}
