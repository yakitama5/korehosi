import 'package:packages_application/src/common/usecase/analytics_usecase.dart';
import 'package:packages_application/src/group/state/current_group_id_provider.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'items_search_query_notifier_provider.g.dart';

/// ほしいものの検索条件を管理するProvider
@riverpod
class ItemsSearchQueryNotifier extends _$ItemsSearchQueryNotifier {
  /// デフォルトクエリの定義
  @override
  ItemsSearchQuery build() {
    _resetWanterOnGroupChange();

    return ItemsSearchQuery.initial;
  }

  /// ほしい人の候補はグループ毎のため、グループが切り替わったら解除する
  void _resetWanterOnGroupChange() {
    var isLoaded = false;
    GroupId? lastGroupId;
    ref.listen(currentGroupIdProvider, fireImmediately: true, (_, next) {
      // 再読込中は直前の値が残るため、確定した値だけを比較する
      if (next.isLoading || !next.hasValue) {
        return;
      }
      if (isLoaded && lastGroupId != next.value) {
        _clearWanter();
      }
      isLoaded = true;
      lastGroupId = next.value;
    });
  }

  void changePurchaseStatus(List<PurchaseStatus> purchaseStatuses) {
    state = state.copyWith(purchaseStatuses: purchaseStatuses);
  }

  void changeItemsOrder(ItemsOrder itemsOrder) {
    state = state.copyWith(itemsOrder: itemsOrder);
  }

  void changeMinimumWishRank(double minimumWishRank) {
    state = state.copyWith(minimumWishRank: minimumWishRank);
  }

  void resetMinimumWishRank() {
    state = state.copyWith(minimumWishRank: null);
  }

  /// 名前の一致で絞り込む
  void changeWanterName(String wanterName) {
    _changeWanter(wanterName: wanterName, onlyUnsetWanter: false);
  }

  /// ほしい人が未設定のものに絞り込む
  void selectUnsetWanter() {
    _changeWanter(wanterName: null, onlyUnsetWanter: true);
  }

  /// 並び順を残して、絞り込み条件をすべて解除する
  void clearFilters() {
    final hadWanter = state.wanterName != null || state.onlyUnsetWanter;
    state = ItemsSearchQuery.initial.copyWith(itemsOrder: state.itemsOrder);
    if (hadWanter) {
      _trackWanter(WanterFilterAction.clear);
    }
  }

  void resetWanter() {
    _changeWanter(wanterName: null, onlyUnsetWanter: false);
  }

  /// 利用者の操作による、ほしい人の条件の変更
  void _changeWanter({
    required String? wanterName,
    required bool onlyUnsetWanter,
  }) {
    if (state.wanterName == wanterName &&
        state.onlyUnsetWanter == onlyUnsetWanter) {
      return;
    }
    state = state.copyWith(
      wanterName: wanterName,
      onlyUnsetWanter: onlyUnsetWanter,
    );
    _trackWanter(
      wanterName != null || onlyUnsetWanter
          ? WanterFilterAction.apply
          : WanterFilterAction.clear,
    );
  }

  /// 利用者の操作でない解除(グループの切り替え)は計測しない
  void _clearWanter() {
    state = state.copyWith(wanterName: null, onlyUnsetWanter: false);
  }

  void _trackWanter(WanterFilterAction action) =>
      trackEvent(ref, WanterFilterApplied(action: action));
}
