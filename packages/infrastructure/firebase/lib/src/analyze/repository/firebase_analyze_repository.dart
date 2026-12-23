import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:infrastructure_firebase/src/item/model/firestore_purchase_model.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_item_repository.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_item_provider.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_purchase_provider.dart';
import 'package:packages_domain/analyze.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

/// Firebaseを利用したリポジトリの実装
class FirebaseAnalyzeRepository
    with RepositoryMixin
    implements AnalyzeRepository {
  const FirebaseAnalyzeRepository(this.ref);

  final Ref ref;

  @override
  Future<ItemPurchaseRate> explorePurchaseRate({
    required GroupId groupId,
    required AgeGroup ageGroup,
    required ItemAnalyzeQuery query,
  }) => ensureDomainException(
    action: () async {
      // ほしい人の絞り込み
      final wanterItems = await _fetchWanterItems(
        groupId: groupId,
        query: query,
      );
      if (wanterItems != null) {
        return _purchaseRate(
          purchasedItemCount: wanterItems.purchases.length,
          itemCount: wanterItems.itemCount,
        );
      }

      // コレクション定義
      final itemCol = ref.read(itemCollectionRefProvider(groupId: groupId));
      final purchaseQuery = createAnalyzeQuery(
        groupId: groupId,
        query: query,
      );

      // 各件数の取得
      final itemCount =
          (await itemCol.count().get().then((doc) => doc.count)) ?? 0;
      final rawPurchasedItemCount = await purchasedOnly(
        purchaseQuery,
      ).count().get().then((doc) => doc.count);

      return _purchaseRate(
        purchasedItemCount: rawPurchasedItemCount ?? 0,
        itemCount: itemCount,
      );
    },
  );

  @override
  Future<MonthlyTotalsPurchases> exploreMonthlyTotals({
    required GroupId groupId,
    required AgeGroup ageGroup,
    required YearMonthRange range,
    required ItemAnalyzeQuery query,
  }) => ensureDomainException(
    action: () async {
      // ほしい人の絞り込み
      final wanterItems = await _fetchWanterItems(
        groupId: groupId,
        query: query,
      );
      if (wanterItems != null) {
        return _monthlyTotals(wanterItems.purchases, range);
      }

      // クエリー定義
      final allTimeTotalQuery = purchasedOnly(
        createAnalyzeQuery(
          groupId: groupId,
          query: query,
        ),
      );

      // 全期間の購入金額の合計を先に取得
      final allTimeTotalPrice = await allTimeTotalQuery
          .aggregate(sum('price'))
          .get()
          .then((res) => res.getSum('price'));

      // 月初めに正規化
      var currentDate = DateTime(range.from.year, range.from.month);
      final lastDate = DateTime(range.to.year, range.to.month);

      // 月別の合計金額の取得
      final totals = <MonthlyTotals>[];
      while (currentDate.isBefore(lastDate) ||
          currentDate.isAtSameMomentAs(lastDate)) {
        // 単月の結果を取得
        final from = Timestamp.fromDate(currentDate);
        final to = Timestamp.fromDate(
          DateTime(
            currentDate.year,
            currentDate.month + 1,
          ).add(const Duration(microseconds: -1)),
        );
        final price = await allTimeTotalQuery
            .where('sentAt', isGreaterThanOrEqualTo: from)
            .where('sentAt', isLessThanOrEqualTo: to)
            .aggregate(sum('price'))
            .get()
            .then((res) => res.getSum('price'));

        // 結果を格納
        totals.add(
          MonthlyTotals(
            yearMonth: YearMonth(
              year: currentDate.year,
              month: currentDate.month,
            ),
            totalPrice: (price ?? 0.0).toInt(),
          ),
        );

        // 次の月へ進める
        currentDate = DateTime(currentDate.year, currentDate.month + 1);
      }

      return MonthlyTotalsPurchases(
        monthlyTotals: totals,
        allTimeTotalPrice: (allTimeTotalPrice ?? 0.0).toInt(),
      );
    },
  );

  /// ほしい人の商品数と、そのうち購入済みの購入情報
  /// ほしい人で絞り込まない場合は`null`
  ///
  /// ほしい人は購入情報に保存されないため、同じIDの商品と突き合わせる。
  Future<({int itemCount, List<Purchase> purchases})?> _fetchWanterItems({
    required GroupId groupId,
    required ItemAnalyzeQuery query,
  }) async {
    final wanterName = query.wanterName;
    if (wanterName == null || wanterName.isEmpty) {
      return null;
    }

    // 通信できない場合に、欠けた結果を集計しないようにサーバーから読む
    final items = await ref
        .read(itemCollectionRefProvider(groupId: groupId))
        .where(wanterNameFilter(wanterName))
        .get(const GetOptions(source: Source.server));
    final purchases = await ref
        .read(purchaseRepositoryProvider)
        .fetchByItemIds(
          groupId: groupId,
          itemIds: [for (final doc in items.docs) ItemId(doc.id)],
        );

    final buyerName = query.buyerName ?? '';
    final buyerNames = nameVariants(buyerName);
    return (
      itemCount: items.docs.length,
      purchases: [
        for (final purchase in purchases.values)
          if (purchase.sentAt != null &&
              (buyerName.isEmpty || buyerNames.contains(purchase.buyerName)))
            purchase,
      ],
    );
  }

  /// かった人の絞り込みを反映したクエリ
  Query<FirestorePurchaseModel> createAnalyzeQuery({
    required GroupId groupId,
    required ItemAnalyzeQuery query,
  }) {
    final collection = ref.read(
      purchaseCollectionRefProvider(groupId: groupId),
    );

    Query<FirestorePurchaseModel> firestoreQuery = collection;

    // かった人の絞り込み条件
    if (query.buyerName case final buyerName? when buyerName.isNotEmpty) {
      firestoreQuery = firestoreQuery.where(
        'buyerName',
        whereIn: nameVariants(buyerName),
      );
    }

    return firestoreQuery;
  }
}

/// 購入率を計算する
///
/// 未購入の商品には「かった人」がないため、かった人の絞り込みは[itemCount]に
/// 含めない。かった人だけで絞り込むと、全商品のうちその人が買った割合になる。
ItemPurchaseRate _purchaseRate({
  required int purchasedItemCount,
  required int itemCount,
}) => ItemPurchaseRate(
  purchasedItemCount: purchasedItemCount,
  itemCount: itemCount,
  purchaseRate: itemCount == 0 ? 0.0 : purchasedItemCount / itemCount,
);

/// 購入済みの[purchases]から、[range]の月別の合計金額を求める
MonthlyTotalsPurchases _monthlyTotals(
  List<Purchase> purchases,
  YearMonthRange range,
) {
  int totalPrice(Iterable<Purchase> purchases) =>
      purchases.fold(0, (total, purchase) => total + (purchase.price ?? 0));

  return MonthlyTotalsPurchases(
    monthlyTotals: range.mapByMonthly(
      (yearMonth, _) => MonthlyTotals(
        yearMonth: yearMonth,
        totalPrice: totalPrice(
          purchases.where(
            (purchase) => switch (purchase.sentAt) {
              final sentAt? => YearMonth.fromDateTime(sentAt) == yearMonth,
              null => false,
            },
          ),
        ),
      ),
    ),
    allTimeTotalPrice: totalPrice(purchases),
  );
}

Query<FirestorePurchaseModel> purchasedOnly(
  Query<FirestorePurchaseModel> query,
) => query.where('sentAt', isNull: false);
