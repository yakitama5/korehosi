import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_shared_preferences/common.dart';
import 'package:infrastructure_shared_preferences/share.dart';
import 'package:packages_domain/share.dart';
import 'package:riverpod/riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'INCOMING_SHARE';

void main() {
  Future<(PendingIncomingShareStore, SharedPreferences)> open([
    Map<String, Object>? values,
  ]) async {
    if (values != null) {
      SharedPreferences.setMockInitialValues(values);
    }
    final preferences = await SharedPreferences.getInstance();
    final storeProvider = Provider<PendingIncomingShareStore>(
      SharedPreferencesPendingIncomingShareStore.new,
    );
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(container.dispose);
    return (container.read(storeProvider), preferences);
  }

  IncomingShare share(String id) => IncomingShare(
    id: IncomingShareId(id),
    receivedAt: DateTime(2026, 12, 23),
    source: IncomingShareSource.iosShareExtension,
    url: Uri.parse('https://example.com/$id?q=1'),
  );

  test('restores the state in another instance', () async {
    final (store, _) = await open({});
    final state = IncomingShareState(
      pending: share('a'),
      draft: share('b'),
      handled: {IncomingShareId('a'): DateTime(2026, 12, 23)},
    );
    await store.write(state);

    final (restored, _) = await open();

    expect(restored.read(), state);
  });

  test('removes the key for an empty state', () async {
    final (store, preferences) = await open({});
    await store.write(IncomingShareState(pending: share('a')));

    await store.write(const IncomingShareState());

    expect(preferences.containsKey(_key), isFalse);
  });

  for (final (name, value) in [
    ('broken', '{'),
    ('unknown version', '{"v":2,"handled":{}}'),
    ('unexpected type', '{"v":1,"handled":[]}'),
  ]) {
    test('drops a $name value', () async {
      final (store, preferences) = await open({_key: value});

      expect(store.read(), const IncomingShareState());
      expect(preferences.containsKey(_key), isFalse);
    });
  }
}
