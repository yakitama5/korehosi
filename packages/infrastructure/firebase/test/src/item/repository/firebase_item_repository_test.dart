import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_item_repository.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_purchase_repository.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';

void main() {
  group('itemsSearchFilter', () {
    const base = ItemsSearchQuery.initial;
    Filter status(String field) =>
        Filter(field, whereIn: ['notPurchased', 'purchasePlan']);
    final wishRank = Filter('wishRank', isGreaterThanOrEqualTo: 2.5);
    final named = Filter('wanterName', isEqualTo: 'Hanako');
    final unset = Filter.or(
      Filter('wanterName', isNull: true),
      Filter('wanterName', isEqualTo: ''),
    );
    void expectFilter(Filter actual, Filter expected) =>
        expect(actual.toJson(), expected.toJson());

    const none = PurchaseStatus.notPurchased;
    const plan = PurchaseStatus.purchasePlan;
    const done = PurchaseStatus.purchased;
    // 選んだ状況, 大人が購入情報で絞るか, 大人のクエリの状況
    final statusCases = <(List<PurchaseStatus>, bool, List<PurchaseStatus>)>[
      ([none], true, [none]),
      ([plan], true, [plan, none]),
      ([done], false, [done]),
      ([none, plan], false, [none, plan]),
      ([none, done], true, [none, done]),
      ([plan, done], true, [plan, done, none]),
      ([none, plan, done], false, [none, plan, done]),
    ];
    for (final (statuses, needsPurchase, adultStatuses) in statusCases) {
      final names = [for (final value in statuses) value.name];

      test('filters $names by the status shown to children', () {
        final query = base.copyWith(purchaseStatuses: statuses);

        expect(
          needsPurchaseToFilter(AgeGroup.adult, statuses),
          needsPurchase,
        );
        expect(needsPurchaseToFilter(AgeGroup.child, statuses), isFalse);
        for (final (ageGroup, expected) in [
          (AgeGroup.adult, adultStatuses),
          (AgeGroup.child, statuses),
        ]) {
          expectFilter(
            itemsSearchFilter(ageGroup: ageGroup, query: query),
            Filter(
              'childViewPurchaseStatus',
              whereIn: [for (final value in expected) value.name],
            ),
          );
        }
      });
    }

    final cases = <(String, ItemsSearchQuery, List<Filter>)>[
      ('wish rank', base.copyWith(minimumWishRank: 2.5), [wishRank]),
      ('wanter name', base.copyWith(wanterName: 'Hanako'), [named]),
      ('unset wanter', base.copyWith(onlyUnsetWanter: true), [unset]),
      (
        'wish rank and wanter name',
        base.copyWith(minimumWishRank: 2.5, wanterName: 'Hanako'),
        [wishRank, named],
      ),
      (
        'wish rank and unset wanter',
        base.copyWith(minimumWishRank: 2.5, onlyUnsetWanter: true),
        [wishRank, unset],
      ),
    ];
    for (final (name, query, filters) in cases) {
      for (final ageGroup in AgeGroup.values) {
        const field = 'childViewPurchaseStatus';

        test('combines the status and $name for $ageGroup', () {
          expectFilter(
            itemsSearchFilter(ageGroup: ageGroup, query: query),
            filters.length == 1
                ? Filter.and(status(field), filters[0])
                : Filter.and(status(field), filters[0], filters[1]),
          );
        });
      }
    }

    for (final name in ['山田 太郎', '山田　太郎']) {
      test('accepts both spaces in "$name"', () {
        expectFilter(
          itemsSearchFilter(
            ageGroup: AgeGroup.adult,
            query: base.copyWith(wanterName: name),
          ),
          Filter.and(
            status('childViewPurchaseStatus'),
            Filter(
              'wanterName',
              whereIn: {name, '山田 太郎', '山田　太郎'}.toList(),
            ),
          ),
        );
      });
    }

    test('rejects a wanter name together with unset', () {
      expect(
        () => base.copyWith(wanterName: 'Hanako', onlyUnsetWanter: true),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('itemsOrderBy', () {
    const base = ItemsSearchQuery.initial;
    final cases = <(ItemOrderKey, double?, List<String>)>[
      (ItemOrderKey.createdAt, null, ['createdAt']),
      (ItemOrderKey.createdAt, 2, ['createdAt', 'wishRank']),
      (ItemOrderKey.name, null, ['name']),
      (ItemOrderKey.name, 2, ['name', 'wishRank']),
      (ItemOrderKey.wishRank, null, ['wishRank']),
      (ItemOrderKey.wishRank, 2, ['wishRank']),
      (ItemOrderKey.wishDate, null, []),
      (ItemOrderKey.wishDate, 2, []),
    ];
    for (final (key, wishRank, fields) in cases) {
      for (final sortOrder in SortOrder.values) {
        test('orders by $fields for $key $sortOrder rank $wishRank', () {
          final orders = itemsOrderBy(
            base.copyWith(
              minimumWishRank: wishRank,
              itemsOrder: ItemsOrder(key: key, sortOrder: sortOrder),
            ),
          );

          expect(orders.map((order) => order.field), fields);
          expect(
            orders.every(
              (order) => order.descending == (sortOrder == SortOrder.desc),
            ),
            isTrue,
          );
        });
      }
    }
  });

  group('purchases of a page', () {
    final ids = [ItemId('a')];

    test('are not read for a child', () async {
      var calls = 0;

      final purchases = await fetchPurchasesForViewer(
        ageGroup: AgeGroup.child,
        itemIds: ids,
        fetch: (_) async {
          calls++;
          return {};
        },
      );

      expect(purchases, isEmpty);
      expect(calls, 0);
    });

    test('are read at once for an adult', () async {
      final requests = <List<ItemId>>[];

      await fetchPurchasesForViewer(
        ageGroup: AgeGroup.adult,
        itemIds: ids,
        fetch: (itemIds) async {
          requests.add(itemIds);
          return {};
        },
      );

      expect(requests, [ids]);
    });

    for (final (count, sizes) in [
      (0, <int>[]),
      (30, [30]),
      (31, [30, 1]),
    ]) {
      test('splits $count IDs into $sizes', () {
        final chunks = chunkForWhereIn(List.generate(count, (i) => i));

        expect(chunks.map((chunk) => chunk.length), sizes);
        expect(chunks.expand((chunk) => chunk), List.generate(count, (i) => i));
      });
    }
  });

  test('normalizes the wanter name before saving', () {
    expect(normalizeWanterName(' 　Hanako 　'), 'Hanako');
    expect(normalizeWanterName('  '), isNull);
    expect(normalizeWanterName(''), isNull);
    expect(normalizeWanterName(null), isNull);
  });

  group('compareWishDates', () {
    final earlier = DateTime(2026, 7, 15);
    final later = DateTime(2026, 8);

    test('sorts dates in the selected direction', () {
      expect(compareWishDates(earlier, later, descending: false), isNegative);
      expect(compareWishDates(earlier, later, descending: true), isPositive);
    });

    test('keeps items without a date at the end', () {
      expect(compareWishDates(null, later, descending: false), isPositive);
      expect(compareWishDates(null, later, descending: true), isPositive);
      expect(compareWishDates(earlier, null, descending: false), isNegative);
    });
  });
}
