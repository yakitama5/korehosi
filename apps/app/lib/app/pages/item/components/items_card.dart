import 'package:flutter/material.dart';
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
        padding: const EdgeInsetsDirectional.only(
          start: 8,
          end: 8,
          top: 8,
          bottom: 8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.name,
              style: tt.titleMedium,
              overflow: TextOverflow.ellipsis,
            ),
            const Gap(4),
            RatingBar.builder(
              itemBuilder: (context, index) => const RatingIcon(),
              initialRating: item.wishRank,
              itemSize: 24,
              // 編集不可
              ignoreGestures: true,
              onRatingUpdate: (value) {},
            ),
            if (item.purchase?.price case final price?)
              Text(
                i18n.item.common.currencyFormat(price: price),
                style: tt.bodyMedium,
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
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(flex: 3, child: head),
          Flexible(flex: 2, child: bottom),
        ],
      ),
    );
  }
}
