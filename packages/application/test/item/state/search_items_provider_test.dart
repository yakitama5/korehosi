import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/group.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  late _Store store;
  late ProviderContainer container;

  setUp(() {
    store = _Store();
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        itemRepositoryProvider.overrideWithValue(store),
        currentGroupIdProvider.overrideWith(_CurrentGroupId.new),
        authUserProvider.overrideWith(
          (ref) => User(
            id: UserId('uid'),
            ageGroup: AgeGroup.adult,
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<PageInfo<Item>> page(int page) {
    final provider = searchItemsProvider(page: page);
    container.listen(provider, (_, _) {});
    return container.read(provider.future);
  }

  int? indexOf(String id) =>
      container.read(itemSearchIndexProvider(itemId: ItemId(id)));

  test('reads every item once, ten at a time', () async {
    final ids = [
      for (var i = 1; i <= 4; i++)
        ...(await page(i)).items.map((item) => item.id.value),
    ];

    expect(ids, store.ids);
    expect(store.requests.map((r) => r.offset), [null, 10, 20, 30]);
    expect(store.requests.map((r) => r.pageSize).toSet(), {10});
  });

  test('reads the pages before a distant page first', () async {
    final third = await page(3);

    expect(third.items.first.id.value, '20');
    expect(store.requests.map((r) => r.offset), [null, 10, 20]);
  });

  test('returns an empty page after the last one', () async {
    store.ids = store.ids.sublist(0, 10);
    await page(1);
    final second = await page(2);

    expect(second.items, isEmpty);
    expect(second.totalCount, 10);
    expect(store.requests, hasLength(2));
  });

  test('reloads the following pages from the new first page', () async {
    await page(1);
    await page(2);
    store.ids = ['new', ...store.ids];
    store.requests.clear();

    container.invalidate(searchItemsProvider(page: 1));
    final second = await page(2);

    expect(second.items.first.id.value, '9');
    expect(store.requests.map((r) => r.offset), [null, 10]);
  });

  test('does not reuse a cursor after the query or group changes', () async {
    await page(1);
    await page(2);

    container.read(itemsSearchQueryProvider.notifier).changeMinimumWishRank(1);
    await page(2);
    await (container.read(currentGroupIdProvider.notifier) as _CurrentGroupId)
        .change('other');
    await page(2);

    // 偽のリポジトリは、別の条件のカーソルを受け取ると失敗する
    expect(store.requests.last.offset, 10);
    expect(store.requests.last.groupId, 'other');
  });

  test('finds the position only in the loaded pages', () async {
    await page(1);
    container
      ..listen(itemSearchIndexProvider(itemId: ItemId('3')), (_, _) {})
      ..listen(itemSearchIndexProvider(itemId: ItemId('15')), (_, _) {});

    expect(indexOf('3'), 3);
    expect(indexOf('15'), isNull);
    expect(store.requests, hasLength(1));

    await page(2);
    container.invalidate(itemSearchIndexProvider);

    expect(indexOf('15'), 15);
    expect(store.requests, hasLength(2));
  });
}

class _CurrentGroupId extends CurrentGroupId {
  String _id = 'family';

  @override
  GroupId build() => GroupId(_id);

  Future<void> change(String id) async {
    _id = id;
    ref.invalidateSelf();
    await future;
  }
}

typedef _Request = ({int? offset, int pageSize, String groupId});

class _Cursor implements ItemsCursor {
  const _Cursor(this.offset, this.groupId, this.query);

  final int offset;
  final GroupId groupId;
  final ItemsSearchQuery query;
}

class _Store extends Fake implements ItemRepository {
  List<String> ids = [for (var i = 0; i < 35; i++) '$i'];
  final requests = <_Request>[];

  @override
  Future<PageInfo<Item>> searchItems({
    ItemsCursor? cursor,
    required int pageSize,
    required GroupId groupId,
    required AgeGroup ageGroup,
    required ItemsSearchQuery query,
  }) async {
    final previous = cursor as _Cursor?;
    if (previous != null &&
        (previous.groupId != groupId || previous.query != query)) {
      throw StateError('A stale cursor was used.');
    }
    requests.add((
      offset: previous?.offset,
      pageSize: pageSize,
      groupId: groupId.value,
    ));

    final start = previous?.offset ?? 0;
    final page = ids.skip(start).take(pageSize).toList();

    return PageInfo(
      items: [
        for (final id in page)
          Item(
            id: ItemId(id),
            name: id,
            wishRank: 1,
            purchaseStatus: PurchaseStatus.notPurchased,
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
      ],
      totalCount: ids.length,
      nextCursor: page.length < pageSize
          ? null
          : _Cursor(start + pageSize, groupId, query),
    );
  }
}
