import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/item.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  test('keeps the wanter name and unset exclusive', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(itemsSearchQueryProvider, (_, _) {});
    final notifier = container.read(itemsSearchQueryProvider.notifier);
    (String?, bool) wanter() {
      final query = container.read(itemsSearchQueryProvider);
      return (query.wanterName, query.onlyUnsetWanter);
    }

    expect(wanter(), (null, false));
    notifier.changeWanterName('Hanako');
    expect(wanter(), ('Hanako', false));
    notifier.selectUnsetWanter();
    expect(wanter(), (null, true));
    notifier.changeWanterName('Taro');
    expect(wanter(), ('Taro', false));
    notifier.resetWanter();
    expect(wanter(), (null, false));
  });
}
