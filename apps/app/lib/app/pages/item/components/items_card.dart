import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/item_summary_labels.dart';
import 'package:flutter_app/app/pages/item/components/items_empty_image.dart';
import 'package:flutter_app/app/pages/item/components/rating_icon.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:gap/gap.dart';
import 'package:packages_core/util.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/item.dart';
import 'package:reactive_flutter_rating_bar/reactive_flutter_rating_bar.dart';

class ItemsCard extends StatelessWidget {
  const ItemsCard({super.key, required this.item, this.onTap, this.onReserve});

  final Item item;
  final VoidCallback? onTap;

  /// 指定した場合のみ「購入予定にする」ボタンを表示する
  final VoidCallback? onReserve;

  static const double _imageHeight = 128;
  static const double _ratingSize = 20;
  static const double _padding = 8;
  static const double _gap = 4;

  /// Gridに並べる際の1件の高さ
  ///
  /// 文字の拡大に合わせて下部の高さを伸ばし、画像の高さは揃える
  static double gridMainAxisExtent(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    double lineHeight(TextStyle? style) =>
        (scaler.scale(style?.fontSize ?? 16) * (style?.height ?? 1.5))
            .ceilToDouble();
    final cardMargin =
        Theme.of(context).cardTheme.margin ?? const EdgeInsets.all(4);

    return cardMargin.vertical +
        _imageHeight +
        _padding * 2 +
        // 商品名
        lineHeight(tt.titleMedium) +
        _gap +
        // ほしい人・状況・価格
        lineHeight(tt.bodyMedium) * 3 +
        _gap +
        _ratingSize;
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    // 画像は先頭1件を利用する
    final imageUrl = item.primaryImageUrl;

    final image = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: (imageUrl == null)
          ? const ItemsEmptyImage(
              width: double.infinity,
              height: double.infinity,
            )
          : NetworkImageWithPlaceholder(imageUrl: imageUrl, fit: BoxFit.cover),
    );

    return _ItemsCommonStyleCard(
      onTap: onTap,
      head: onReserve == null
          ? image
          : Stack(
              children: [
                image,
                PositionedDirectional(
                  top: 4,
                  end: 4,
                  child: IconButton.filledTonal(
                    onPressed: onReserve,
                    tooltip: i18n.item.itemPage.reserve,
                    icon: const Icon(Icons.add_shopping_cart),
                  ),
                ),
              ],
            ),
      bottom: Padding(
        padding: const EdgeInsetsDirectional.all(_padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.name,
              style: tt.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Gap(_gap),
            ItemWanterLabel(wanterName: item.wanterName),
            ItemPurchaseStatusLabel(purchaseStatus: item.purchaseStatus),
            if (item.purchase?.price case final price?)
              Text(
                i18n.item.common.currencyFormat(price: price),
                style: tt.bodyMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            const Spacer(),
            RatingBar.builder(
              itemBuilder: (context, index) => const RatingIcon(),
              initialRating: item.wishRank,
              itemSize: _ratingSize,
              // 編集不可
              ignoreGestures: true,
              onRatingUpdate: (value) {},
            ),
          ],
        ),
      ),
    );
  }
}

class ItemsErrorCard extends StatelessWidget {
  const ItemsErrorCard({
    super.key,
    required this.indexInPage,
    required this.isLoading,
    required this.error,
    this.onRetry,
  });

  final int indexInPage;
  final bool isLoading;
  final String error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    logger.e(error);
    final cs = Theme.of(context).colorScheme;

    return indexInPage == 0
        ? _ItemsCommonStyleCard(
            onTap: onRetry,
            head: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ColoredBox(
                color: cs.errorContainer,
                child: const Center(child: Icon(Icons.error)),
              ),
            ),
            bottom: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: 8,
                end: 8,
                top: 8,
                bottom: 8,
              ),
              child: Text(error),
            ),
          )
        : const SizedBox.shrink();
  }
}

class _ItemsCommonStyleCard extends StatelessWidget {
  const _ItemsCommonStyleCard({
    this.onTap,
    required this.head,
    required this.bottom,
  });

  final VoidCallback? onTap;
  final Widget head;
  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    return ElevatedCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: ItemsCard._imageHeight,
            width: double.infinity,
            child: head,
          ),
          Expanded(child: bottom),
        ],
      ),
    );
  }
}
