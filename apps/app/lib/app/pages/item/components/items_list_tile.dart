import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/item_summary_labels.dart';
import 'package:flutter_app/app/pages/item/components/items_empty_image.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:packages_designsystem/i18n.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/item.dart';

class ItemsListTile extends StatelessWidget with PresentationMixin {
  const ItemsListTile({
    super.key,
    required this.item,
    this.onTap,
    this.onDelete,
    this.onReserve,
  });

  final Item item;
  final VoidCallback? onTap;
  final Future<void> Function()? onDelete;

  /// 指定した場合のみ「購入予定にする」ボタンを表示する
  final VoidCallback? onReserve;

  @override
  Widget build(BuildContext context) {
    // 画像は先頭1件を利用する
    final imageUrl = item.primaryImageUrl;

    final colorScheme = Theme.of(context).colorScheme;

    return Slidable(
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => _confirmAndDelete(context),
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
            icon: Icons.delete,
            label: commonI18n.common.delete,
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: (imageUrl == null)
              ? const ItemsEmptyImage(width: 96, height: double.infinity)
              : NetworkImageWithPlaceholder(
                  imageUrl: imageUrl,
                  width: 96,
                  fit: BoxFit.cover,
                ),
        ),
        subtitle: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ItemWanterLabel(wanterName: item.wanterName),
            ItemPurchaseStatusLabel(purchaseStatus: item.purchaseStatus),
            if (item.purchase?.price case final price?)
              Text(
                i18n.item.common.currencyFormat(price: price),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        trailing: onReserve == null
            ? null
            : IconButton(
                onPressed: onReserve,
                tooltip: i18n.item.itemPage.reserve,
                icon: const Icon(Icons.add_shopping_cart),
              ),
      ),
    );
  }

  Future<void> _confirmAndDelete(BuildContext context) async {
    final delete = onDelete;
    if (delete == null) {
      return;
    }

    final messages = commonI18n.common.deleteConfirmDialog;
    final result = await showOkCancelAlertDialog(
      context: context,
      title: messages.title,
      message: messages.message(name: item.name),
    );
    if (result != OkCancelResult.ok || !context.mounted) {
      return;
    }

    await execute(
      action: delete,
      successMessage: commonI18n.common.deletionComplete,
    );
  }
}

class ItemsShimmerListTileLeading extends StatelessWidget {
  const ItemsShimmerListTileLeading({super.key});

  @override
  Widget build(BuildContext context) {
    return const ShimmerWidget.rectangular(height: double.infinity, width: 96);
  }
}
