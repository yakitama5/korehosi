// Query is sealed for production implementations; this test double only records
// the filter passed by the repository helper.
// ignore_for_file: must_be_immutable, subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/analyze/repository/firebase_analyze_repository.dart';
import 'package:infrastructure_firebase/src/common/state/firestore_provider.dart';
import 'package:infrastructure_firebase/src/item/model/firestore_purchase_model.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_purchase_repository.dart';
import 'package:packages_domain/analyze.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

import '../../../test_utils/fake_firestore.dart';

class _RecordingPurchaseQuery implements Query<FirestorePurchaseModel> {
  Object? field;
  bool? isNull;

  @override
  Query<FirestorePurchaseModel> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    this.field = field;
    this.isNull = isNull;
    return this;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('purchasedOnly filters out purchases without a sent date', () {
    final query = _RecordingPurchaseQuery();

    expect(purchasedOnly(query), same(query));
    expect(query.field, 'sentAt');
    expect(query.isNull, isFalse);
  });

  group('filters', () {
    final groupId = GroupId('group');
    final range = YearMonthRange(
      from: const YearMonth(year: 2025, month: 12),
      to: const YearMonth(year: 2026, month: 2),
    );
    late FakeFirestore database;
    late AnalyzeRepository repository;

    setUp(() {
      database = FakeFirestore();
      final container = ProviderContainer(
        overrides: [
          firestoreProvider.overrideWithValue(database),
          purchaseRepositoryProvider.overrideWith(
            FirebasePurchaseRepository.new,
          ),
          analyzeRepositoryProvider.overrideWith(FirebaseAnalyzeRepository.new),
        ],
      );
      addTearDown(container.dispose);
      repository = container.read(analyzeRepositoryProvider);

      // ID, ほしい人, かった人 (nullは購入情報なし), 金額, 渡した日
      final rows = [
        ('h1', 'Hanako', 'Papa', 100, DateTime(2025, 12)),
        ('h2', 'Hanako', 'Papa', 200, DateTime(2025, 12, 31, 23, 59, 59)),
        ('h3', 'Hanako', 'Mama', 400, DateTime(2026, 2, 28)),
        // 期間外
        ('h4', 'Hanako', 'Mama', 800, DateTime(2025, 11, 30, 23, 59, 59)),
        // 金額が未入力
        ('h5', 'Hanako', 'Mama', null, DateTime(2026, 2)),
        // 購入予定と未購入
        ('h6', 'Hanako', 'Papa', 1600, null),
        ('h7', 'Hanako', null, null, null),
        ('t1', 'Taro', 'Papa', 3200, DateTime(2026)),
        ('n1', null, 'Mama', 6400, DateTime(2026)),
        ('s1', '山田　太郎', 'Papa', 12800, DateTime(2026)),
      ];
      database.collections['groups/group/items'] = {
        for (final (id, wanterName, _, _, _) in rows)
          id: {
            'id': id,
            'name': id,
            'wanterName': wanterName,
            'wishRank': 1,
            // 集計は購入情報だけを使う
            'purchaseStatus': 'notPurchased',
            'childViewPurchaseStatus': 'notPurchased',
          },
      };
      database.collections['groups/group/purchases'] = {
        for (final (id, _, buyerName, price, sentAt) in rows)
          if (buyerName != null)
            id: {
              'id': id,
              'buyerName': buyerName,
              'price': price,
              'surprise': false,
              'sentAt': sentAt == null ? null : Timestamp.fromDate(sentAt),
              'uid': 'user',
              'createdAt': Timestamp(1, 0),
              'updatedAt': Timestamp(1, 0),
            },
      };
    });

    // 条件, 購入数, 商品数, 12月から2月の金額, 全期間の金額
    final cases = [
      (const ItemAnalyzeQuery(), 8, 10, [300, 22400, 400], 23900),
      (
        const ItemAnalyzeQuery(buyerName: 'Papa'),
        4,
        10,
        [300, 16000, 0],
        16300,
      ),
      (
        const ItemAnalyzeQuery(wanterName: 'Hanako'),
        5,
        7,
        [300, 0, 400],
        1500,
      ),
      (
        const ItemAnalyzeQuery(wanterName: 'Hanako', buyerName: 'Papa'),
        2,
        7,
        [300, 0, 0],
        300,
      ),
      (
        const ItemAnalyzeQuery(wanterName: 'Taro', buyerName: 'Mama'),
        0,
        1,
        [0, 0, 0],
        0,
      ),
      // 候補の名前は半角空白で保存されている
      (
        const ItemAnalyzeQuery(wanterName: '山田 太郎'),
        1,
        1,
        [0, 12800, 0],
        12800,
      ),
      (const ItemAnalyzeQuery(wanterName: 'Nobody'), 0, 0, [0, 0, 0], 0),
    ];
    for (final (query, purchased, count, monthly, allTime) in cases) {
      test('$query', () async {
        final rate = await repository.explorePurchaseRate(
          groupId: groupId,
          ageGroup: AgeGroup.adult,
          query: query,
        );
        final totals = await repository.exploreMonthlyTotals(
          groupId: groupId,
          ageGroup: AgeGroup.adult,
          range: range,
          query: query,
        );

        expect(rate.purchasedItemCount, purchased);
        expect(rate.itemCount, count);
        expect(rate.purchaseRate, count == 0 ? 0 : purchased / count);
        expect(totals.monthlyTotals.map((e) => e.yearMonth), const [
          YearMonth(year: 2025, month: 12),
          YearMonth(year: 2026, month: 1),
          YearMonth(year: 2026, month: 2),
        ]);
        expect(totals.monthlyTotals.map((e) => e.totalPrice), monthly);
        expect(totals.allTimeTotalPrice, allTime);
      });
    }

    test('ignores the width of spaces in the buyer name', () async {
      final purchases = database.collections['groups/group/purchases']!;
      purchases['h3']!['buyerName'] = '佐藤　次郎';
      purchases['n1']!['buyerName'] = '佐藤 次郎';

      for (final buyerName in ['佐藤 次郎', '佐藤　次郎']) {
        for (final (wanterName, purchased, monthly) in [
          (null, 2, [0, 6400, 400]),
          ('Hanako', 1, [0, 0, 400]),
        ]) {
          final query = ItemAnalyzeQuery(
            wanterName: wanterName,
            buyerName: buyerName,
          );
          final rate = await repository.explorePurchaseRate(
            groupId: groupId,
            ageGroup: AgeGroup.adult,
            query: query,
          );
          final totals = await repository.exploreMonthlyTotals(
            groupId: groupId,
            ageGroup: AgeGroup.adult,
            range: range,
            query: query,
          );

          expect(rate.purchasedItemCount, purchased, reason: '$query');
          expect(totals.monthlyTotals.map((e) => e.totalPrice), monthly);
          expect(totals.allTimeTotalPrice, monthly.reduce((a, b) => a + b));
        }
      }
    });

    test('totals more than 30 items of a wanter from the server', () async {
      for (var i = 0; i < 31; i++) {
        final id = 'j$i';
        database.collections['groups/group/items']![id] = {
          ...database.collections['groups/group/items']!['h1']!,
          'id': id,
          'wanterName': 'Ken',
        };
        database.collections['groups/group/purchases']![id] = {
          ...database.collections['groups/group/purchases']!['h1']!,
          'id': id,
        };
      }
      const query = ItemAnalyzeQuery(wanterName: 'Ken');

      final rate = await repository.explorePurchaseRate(
        groupId: groupId,
        ageGroup: AgeGroup.adult,
        query: query,
      );
      final totals = await repository.exploreMonthlyTotals(
        groupId: groupId,
        ageGroup: AgeGroup.adult,
        range: range,
        query: query,
      );

      expect((rate.purchasedItemCount, rate.itemCount), (31, 31));
      expect(totals.allTimeTotalPrice, 3100);
      expect(
        database.queryReads,
        contains(('groups/group/purchases', Source.server)),
      );
      expect(database.queryReads.map((e) => e.$2), everyElement(Source.server));
    });

    test('follows a change of the wanter on the item', () async {
      database.collections['groups/group/items']!['h1']!['wanterName'] = 'Taro';

      final rate = await repository.explorePurchaseRate(
        groupId: groupId,
        ageGroup: AgeGroup.adult,
        query: const ItemAnalyzeQuery(wanterName: 'Taro'),
      );

      expect((rate.purchasedItemCount, rate.itemCount), (2, 2));
    });
  });
}
