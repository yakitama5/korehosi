import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:packages_domain/src/common/value_object/sort_order.dart';
import 'package:packages_domain/src/item/value_object/item_order_key.dart';
import 'package:packages_domain/src/item/value_object/items_order.dart';
import 'package:packages_domain/src/item/value_object/purchase_status.dart';

part 'items_search_query.freezed.dart';

/// ほしい物
@freezed
abstract class ItemsSearchQuery with _$ItemsSearchQuery {
  @Assert(
    'wanterName == null || !onlyUnsetWanter',
    'wanterName and onlyUnsetWanter are exclusive',
  )
  const factory ItemsSearchQuery({
    double? minimumWishRank,

    /// ほしい人の名前 (完全一致)
    String? wanterName,

    /// ほしい人が未設定のものだけに絞り込む
    @Default(false) bool onlyUnsetWanter,
    required List<PurchaseStatus> purchaseStatuses,
    required ItemsOrder itemsOrder,
  }) = _ItemsSearchQuery;

  const ItemsSearchQuery._();

  /// 既定の検索条件
  static const initial = ItemsSearchQuery(
    purchaseStatuses: [
      PurchaseStatus.notPurchased,
      PurchaseStatus.purchasePlan,
    ],
    itemsOrder: ItemsOrder(
      key: ItemOrderKey.createdAt,
      sortOrder: SortOrder.desc,
    ),
  );

  /// 適用中の絞り込み条件の件数
  ///
  /// 並び順は見え方の設定のため含めない
  int get activeFilterCount {
    final statuses = purchaseStatuses.toSet();
    final isDefaultStatuses =
        statuses.length == initial.purchaseStatuses.length &&
        statuses.containsAll(initial.purchaseStatuses);

    return [
      !isDefaultStatuses,
      minimumWishRank != null,
      wanterName != null || onlyUnsetWanter,
    ].where((isActive) => isActive).length;
  }
}
