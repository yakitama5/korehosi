// SDKの型を差し替えて、保存した内容と読み取りを確認する
// ignore_for_file: avoid_implementing_value_types

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/common/state/firebase_storage_provider.dart';
import 'package:infrastructure_firebase/src/common/state/firestore_provider.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_item_repository.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_purchase_repository.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

import '../../../test_utils/fake_firestore.dart';

/// 商品に大人の状況を持たせずに、大人の一覧が同じ結果になることの確認
void main() {
  const items = 'groups/group/items';
  const purchases = 'groups/group/purchases';
  const none = PurchaseStatus.notPurchased;
  const plan = PurchaseStatus.purchasePlan;
  const done = PurchaseStatus.purchased;
  final groupId = GroupId('group');

  // 購入情報 (サプライズか, 送付済みか), 大人の状況, 子どもに見せる状況
  const kinds = <((bool, bool)?, PurchaseStatus, PurchaseStatus)>[
    (null, none, none),
    ((true, false), plan, none),
    ((false, false), plan, plan),
    ((true, true), done, done),
    ((false, true), done, done),
  ];

  late FakeFirestore database;
  late ItemRepository repository;

  setUp(() {
    database = FakeFirestore();
    final container = ProviderContainer(
      overrides: [
        firestoreProvider.overrideWithValue(database),
        firebaseStorageProvider.overrideWithValue(_Storage()),
        itemRepositoryProvider.overrideWith(FirebaseItemRepository.new),
        purchaseRepositoryProvider.overrideWith(FirebasePurchaseRepository.new),
      ],
    );
    addTearDown(container.dispose);
    repository = container.read(itemRepositoryProvider);
  });

  Map<String, dynamic> itemData(
    String id, {
    PurchaseStatus childView = none,
    double wishRank = 1,
    String? wanterName,
    int created = 0,
    DateTime? wishDate,
    List<String>? urls,
  }) => {
    'id': id,
    'name': 'name ${id.hashCode % 4}',
    'wishRank': wishRank,
    'wanterName': wanterName,
    'wishDate': wishDate == null ? null : Timestamp.fromDate(wishDate),
    'urls': urls,
    'purchaseStatus': childView.name,
    'childViewPurchaseStatus': childView.name,
    'createdAt': Timestamp(1000 + created, 0),
    'updatedAt': Timestamp(1000 + created, 0),
  };

  Map<String, dynamic> purchaseData(
    String id, {
    required bool surprise,
    required bool sent,
  }) => {
    'id': id,
    'surprise': surprise,
    'sentAt': sent ? Timestamp(2000, 0) : null,
    'uid': 'other',
    'createdAt': Timestamp(2000, 0),
    'updatedAt': Timestamp(2000, 0),
  };

  /// 全種類の購入情報を持つ商品を、各4件用意する
  Map<String, PurchaseStatus> seed() {
    final adultStatuses = <String, PurchaseStatus>{};
    database.collections[items] = {};
    database.collections[purchases] = {};
    for (var i = 0; i < kinds.length * 4; i++) {
      final id = 'item${i.toString().padLeft(2, '0')}';
      final (purchase, adult, child) = kinds[i % kinds.length];
      adultStatuses[id] = adult;
      database.collections[items]![id] = itemData(
        id,
        childView: child,
        wishRank: 1.0 + i % 3,
        wanterName: i.isEven ? 'Hanako' : null,
        created: i % 7,
        wishDate: i % 4 == 0 ? null : DateTime(2026, 1 + i % 5),
      );
      if (purchase case (final surprise, final sent)) {
        database.collections[purchases]![id] = purchaseData(
          id,
          surprise: surprise,
          sent: sent,
        );
      }
    }
    return adultStatuses;
  }

  Future<PageInfo<Item>> search(
    ItemsSearchQuery query, {
    AgeGroup ageGroup = AgeGroup.adult,
    ItemsCursor? cursor,
    int pageSize = 3,
  }) => repository.searchItems(
    cursor: cursor,
    pageSize: pageSize,
    groupId: groupId,
    ageGroup: ageGroup,
    query: query,
  );

  /// 最後のページまでたどる
  Future<List<Item>> searchAll(ItemsSearchQuery query) async {
    final result = <Item>[];
    int? totalCount;
    ItemsCursor? cursor;
    do {
      final page = await search(query, cursor: cursor);
      totalCount ??= page.totalCount;
      expect(page.totalCount, totalCount);
      result.addAll(page.items);
      cursor = page.nextCursor;
    } while (cursor != null);
    expect(result, hasLength(totalCount));
    return result;
  }

  /// 並び順の基準になる値
  Object? sortValue(ItemOrderKey key, String id) {
    final data = database.collections[items]![id]!;
    return switch (key) {
      ItemOrderKey.name => data['name'],
      ItemOrderKey.wishRank => data['wishRank'],
      ItemOrderKey.createdAt => data['createdAt'],
      ItemOrderKey.wishDate => data['wishDate'],
    };
  }

  final statusSubsets = [
    [none],
    [plan],
    [done],
    [none, plan],
    [none, done],
    [plan, done],
    [none, plan, done],
  ];

  final conditions = <(String, ItemsSearchQuery)>[
    ('no condition', ItemsSearchQuery.initial),
    (
      'wish rank',
      ItemsSearchQuery.initial.copyWith(minimumWishRank: 2),
    ),
    (
      'wanter name',
      ItemsSearchQuery.initial.copyWith(wanterName: 'Hanako'),
    ),
    (
      'wish rank and unset wanter',
      ItemsSearchQuery.initial.copyWith(
        minimumWishRank: 2,
        onlyUnsetWanter: true,
      ),
    ),
  ];

  for (final (name, condition) in conditions) {
    test('returns the items of the adult status with $name', () async {
      final adultStatuses = seed();
      bool matches(String id) {
        final data = database.collections[items]![id]!;
        return (data['wishRank'] as double) >=
                (condition.minimumWishRank ?? 0) &&
            (condition.wanterName == null ||
                data['wanterName'] == condition.wanterName) &&
            (!condition.onlyUnsetWanter || data['wanterName'] == null);
      }

      for (final statuses in statusSubsets) {
        for (final key in ItemOrderKey.values) {
          for (final sortOrder in SortOrder.values) {
            final reason = '$statuses $key $sortOrder';
            final expected =
                [
                  for (final MapEntry(key: id, value: status)
                      in adultStatuses.entries)
                    if (statuses.contains(status) && matches(id)) id,
                ]..sort((left, right) {
                  final a = sortValue(key, left);
                  final b = sortValue(key, right);
                  final descending = sortOrder == SortOrder.desc;
                  if (key == ItemOrderKey.wishDate) {
                    return compareWishDates(
                      (a as Timestamp?)?.toDate(),
                      (b as Timestamp?)?.toDate(),
                      descending: descending,
                    );
                  }
                  final result = (a! as Comparable<Object?>).compareTo(b);
                  return descending ? -result : result;
                });

            final actual = await searchAll(
              condition.copyWith(
                purchaseStatuses: statuses,
                itemsOrder: ItemsOrder(key: key, sortOrder: sortOrder),
              ),
            );

            final ids = [for (final item in actual) item.id.value];
            expect(ids, unorderedEquals(expected), reason: reason);
            expect(
              [for (final id in ids) sortValue(key, id)],
              [for (final id in expected) sortValue(key, id)],
              reason: reason,
            );
            for (final item in actual) {
              expect(item.purchaseStatus, adultStatuses[item.id.value]);
            }
          }
        }
      }
    });
  }

  test('reads only the page for the default condition', () async {
    seed();

    final first = await search(ItemsSearchQuery.initial);
    await search(ItemsSearchQuery.initial, cursor: first.nextCursor);

    expect(database.counts, [items]);
    expect(
      [
        for (final (path, count) in database.readCounts)
          if (path == items) count,
      ],
      [3, 3],
    );
  });

  test('does not read the items again for the next filtered page', () async {
    seed();
    final query = ItemsSearchQuery.initial.copyWith(purchaseStatuses: [plan]);

    final first = await search(query);
    database.readCounts.clear();
    final second = await search(query, cursor: first.nextCursor);

    expect(second.items, hasLength(3));
    expect(database.readCounts, isEmpty);
    expect(database.counts, isEmpty);
  });

  test('shows the purchases used to filter on the next page', () async {
    for (final (status, reserve) in [(none, true), (plan, false)]) {
      seed();
      final query = ItemsSearchQuery.initial.copyWith(
        purchaseStatuses: [status],
      );
      final first = await search(query);

      // ページをたどる間に、他の大人が予約・解除する
      if (reserve) {
        for (final id in database.collections[items]!.keys) {
          database.collections[purchases]!.putIfAbsent(
            id,
            () => purchaseData(id, surprise: true, sent: false),
          );
        }
      } else {
        database.collections[purchases]!.clear();
      }

      var cursor = first.nextCursor;
      expect(cursor, isNotNull);
      while (cursor != null) {
        final page = await search(query, cursor: cursor);
        for (final item in page.items) {
          expect(item.purchaseStatus, status, reason: item.id.value);
          expect(item.purchase != null, status == plan, reason: item.id.value);
        }
        cursor = page.nextCursor;
      }
    }
  });

  test('does not read purchases for a child', () async {
    seed();

    for (final statuses in statusSubsets) {
      final page = await search(
        ItemsSearchQuery.initial.copyWith(purchaseStatuses: statuses),
        ageGroup: AgeGroup.child,
        pageSize: 100,
      );
      // サプライズの予定は「未購入」として扱う
      expect(
        page.totalCount,
        4 * kinds.where((kind) => statuses.contains(kind.$3)).length,
      );
    }
    expect(
      database.readCounts.map((read) => read.$1),
      isNot(contains(purchases)),
    );
  });

  test('adds an item with the same status for both fields', () async {
    final item = await repository.add(
      groupId: groupId,
      name: 'new',
      wishRank: 1,
    );

    final saved = database.collections[items]![item.id.value]!;
    expect(saved['purchaseStatus'], none.name);
    expect(saved['childViewPurchaseStatus'], none.name);
  });

  test('reads an item without the status for previous apps', () async {
    database.collections[items] = {
      'a': itemData('a', childView: plan)..remove('purchaseStatus'),
    };

    final page = await search(ItemsSearchQuery.initial, pageSize: 10);
    final child = await repository.fetchByGroupIdAndItemId(
      groupId: groupId,
      itemId: ItemId('a'),
      ageGroup: AgeGroup.child,
    );

    expect(page.totalCount, 1);
    expect(child!.purchaseStatus, plan);
  });

  test('hides a surprise plan from the duplicate check of a child', () async {
    const url = 'https://example.com/a';
    database.collections[items] = {
      'a': itemData('a', urls: [url]),
      'b': itemData('b', urls: ['https://example.com/b']),
    };
    database.collections[purchases] = {
      'a': purchaseData('a', surprise: true, sent: false),
    };

    Future<List<PurchaseStatus>> find(AgeGroup ageGroup) async => [
      for (final item in await repository.findByNormalizedUrls(
        groupId: groupId,
        ageGroup: ageGroup,
        urls: {url},
      ))
        item.purchaseStatus,
    ];

    expect(await find(AgeGroup.child), [none]);
    expect(
      database.readCounts.map((read) => read.$1),
      isNot(contains(purchases)),
    );
    expect(await find(AgeGroup.adult), [plan]);
  });
}

class _Storage extends Fake implements FirebaseStorage {}
