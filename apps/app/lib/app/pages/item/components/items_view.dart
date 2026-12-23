import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/items_card.dart';
import 'package:flutter_app/app/pages/item/components/items_empty_view.dart';
import 'package:flutter_app/app/pages/item/components/items_error_list_tile.dart';
import 'package:flutter_app/app/pages/item/components/items_group_selection_warning_listener.dart';
import 'package:flutter_app/app/pages/item/components/items_list_tile.dart';
import 'package:flutter_app/app/pages/item/components/reserve_purchase_bottom_sheet.dart';
import 'package:flutter_app/app/routes/importer.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:nested/nested.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_core/util.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';

class ItemsView extends HookConsumerWidget {
  const ItemsView({super.key, required this.viewLayout});

  final ViewLayout viewLayout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // タイルは一覧の更新で作り直されるため、シートの呼び出し元には一覧を使う
    final listContext = context;

    // 先頭ページを固定で取得
    // エラーハンドリングはコンテンツ取得部分で行うため`valueOrNull`で無視する
    final result = ref.watch(searchItemsProvider(page: 1)).value;
    final isAdult =
        ref.watch(authUserProvider).value?.ageGroup == AgeGroup.adult;

    return Nested(
      children: const [
        ItemsGroupSelectionWarningListener(),
        ItemsEmptyListener(),
      ],
      child: SliverSwitchLayoutViewBuilder(
        viewLayout: viewLayout,
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          mainAxisExtent: ItemsCard.gridMainAxisExtent(context),
        ),
        itemCount: result?.totalCount ?? itemsPageConfig.pageSize,
        itemBuilder: (context, index) {
          final page = index ~/ itemsPageConfig.pageSize + 1;
          final indexInPage = index % itemsPageConfig.pageSize;
          final response = ref.watch(searchItemsProvider(page: page));

          return response.when(
            data: (data) {
              // 空表示。条件の変更中は1ページ目が直前の件数を持ち、
              // 後ろのページが先に届くと範囲外になる
              if (indexInPage >= data.items.length) {
                return const SizedBox.shrink();
              }

              final item = data.items[indexInPage];
              // 購入情報を扱えるのは大人で、未予約のものだけ
              final onReserve = isAdult && item.purchase == null
                  ? () => ReservePurchaseBottomSheet.show(
                      context: listContext,
                      ref: ref,
                      item: item,
                      entry: PurchaseEntry.list,
                    )
                  : null;
              return switch (viewLayout) {
                ViewLayout.grid => ItemsCard(
                  key: ValueKey(item),
                  item: item,
                  onTap: () => onSelect(context, ref, item.id),
                  onReserve: onReserve,
                ),
                ViewLayout.list => ItemsListTile(
                  key: ValueKey(item),
                  item: item,
                  onTap: () => onSelect(context, ref, item.id),
                  onDelete: () =>
                      ref.read(itemUsecaseProvider).delete(itemId: item.id),
                  onReserve: onReserve,
                ),
              };
            },
            loading: () => _ShimmerTile(viewLayout: viewLayout),
            error: (error, stackTrace) => _ErrorView(
              viewLayout: viewLayout,
              error: error,
              stackTrace: stackTrace,
              isLoading: response.isLoading,
              indexInPage: indexInPage,
              // 失敗は一覧に表示されるため、ここでは無視する
              onRetry: () =>
                  ref.read(itemUsecaseProvider).refreshSearchItems().ignore(),
            ),
          );
        },
      ),
    );
  }

  void onSelect(BuildContext context, WidgetRef ref, ItemId itemId) {
    ItemRouteData(itemId.value).go(context);
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.viewLayout,
    required this.error,
    required this.stackTrace,
    required this.isLoading,
    required this.indexInPage,
    this.onRetry,
  });

  final ViewLayout viewLayout;
  final bool isLoading;
  final int indexInPage;
  final Object error;
  final StackTrace stackTrace;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    // 内部情報を含むため、詳細はログにのみ出力する
    logger.e('Failed to load items', error: error, stackTrace: stackTrace);
    final message = i18n.item.itemsPage.loadError;

    return switch (viewLayout) {
      ViewLayout.grid => ItemsErrorCard(
        indexInPage: indexInPage,
        isLoading: isLoading,
        error: message,
        onRetry: onRetry,
      ),
      ViewLayout.list => ItemsErrorListTile(
        indexInPage: indexInPage,
        isLoading: isLoading,
        error: message,
        onRetry: onRetry,
      ),
    };
  }
}

class _ShimmerTile extends StatelessWidget {
  const _ShimmerTile({required this.viewLayout});
  final ViewLayout viewLayout;

  @override
  Widget build(BuildContext context) {
    return switch (viewLayout) {
      ViewLayout.list => const _ShimmerListTile(),
      ViewLayout.grid => const ShimmerWidget.rectangular(height: 60),
    };
  }
}

class _ShimmerListTile extends StatelessWidget {
  const _ShimmerListTile();

  @override
  Widget build(BuildContext context) {
    // プライベートWidgetのためマジックナンバーを許容
    return const ListTile(
      title: ShimmerWidget.rectangular(height: 24),
      subtitle: ShimmerWidget.rectangular(height: 16),
      leading: ItemsShimmerListTileLeading(),
    );
  }
}
