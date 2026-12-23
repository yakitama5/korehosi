import 'package:freezed_annotation/freezed_annotation.dart';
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
}
