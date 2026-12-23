import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_item_repository.dart';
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

    test('uses the status field of the age group', () {
      expectFilter(
        itemsSearchFilter(ageGroup: AgeGroup.adult, query: base),
        status('purchaseStatus'),
      );
      expectFilter(
        itemsSearchFilter(ageGroup: AgeGroup.child, query: base),
        status('childViewPurchaseStatus'),
      );
    });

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
      for (final (ageGroup, field) in [
        (AgeGroup.adult, 'purchaseStatus'),
        (AgeGroup.child, 'childViewPurchaseStatus'),
      ]) {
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
            status('purchaseStatus'),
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
