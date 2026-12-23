import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/item_detail_pager.dart';
import 'package:flutter_app/app/pages/item/components/item_images.dart';
import 'package:flutter_app/app/pages/item/components/item_transfer_group_bottom_sheet.dart';
import 'package:flutter_app/app/pages/item/components/rating_icon.dart';
import 'package:flutter_app/app/pages/item/components/reserve_purchase_bottom_sheet.dart';
import 'package:flutter_app/app/pages/item/extension/purchase_status_icon_extension.dart';
import 'package:flutter_app/app/routes/src/routes_data.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:packages_application/common.dart';
import 'package:packages_application/group.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/i18n.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:reactive_flutter_rating_bar/reactive_flutter_rating_bar.dart';

class ItemPage extends HookConsumerWidget {
  const ItemPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider);
    final item = ref.watch(ItemDetailProviders.itemProvider);
    final searchItems = ref.watch(searchAllItemsProvider);
    _useDetailViewed(ref, item, user);

    // 欲しい物と購入情報に応じて判定を行う
    return switch ((item, user)) {
      // どちらかがエラーの場合はエラー
      (AsyncError(error: final error, stackTrace: final stackTrace), _) ||
      (
        _,
        AsyncError(error: final error, stackTrace: final stackTrace),
      ) => ErrorView(error, stackTrace),

      // 再読み込み中も直前の値を表示し続ける。
      // 画面を作り直すと、スワイプした位置やシートの呼び出し元が失われる

      // 欲しい物が見つからない場合は削除された扱い
      (
        AsyncValue(hasValue: true, value: null),
        AsyncValue(hasValue: true),
      ) =>
        ErrorView(i18n.item.itemPage.deletedItem, null),

      // 欲しい物が存在する場合は明細を表示
      (
        AsyncValue(value: final Item itemData),
        AsyncValue(value: final User userData),
      ) =>
        _SwipeableItemDetailView(
          initialItem: itemData,
          user: userData,
          searchItems: searchItems.value,
        ),

      // 一瞬なので初回のローディング中は何も表示しない
      _ => const SizedBox.shrink(),
    };
  }

  /// 開いたrouteの欲しい物を最初に表示できた時に、1回だけ計測する
  void _useDetailViewed(
    WidgetRef ref,
    AsyncValue<Item?> item,
    AsyncValue<User?> user,
  ) {
    final viewedId = useRef<ItemId?>(null);
    // 別の欲しい物を開いた直後は直前の値が残るため、読込の完了を待つ
    final shownId =
        !item.isLoading &&
            !item.hasError &&
            !user.hasError &&
            user.value != null
        ? item.value?.id
        : null;
    useEffect(() {
      if (shownId != null && viewedId.value != shownId) {
        viewedId.value = shownId;
        ref.read(analyticsUsecaseProvider).track(const ItemDetailViewed());
      }
      return null;
    }, [shownId]);
  }
}

class _SwipeableItemDetailView extends StatelessWidget {
  const _SwipeableItemDetailView({
    required this.initialItem,
    required this.user,
    required this.searchItems,
  });

  final Item initialItem;
  final User user;
  final List<Item>? searchItems;

  @override
  Widget build(BuildContext context) {
    final items = searchItems;
    if (items == null || !items.any((item) => item.id == initialItem.id)) {
      return _ItemDetailView(item: initialItem, user: user);
    }

    return ItemDetailPager(
      // 通知などで別の欲しい物を開いた場合は、そのページから表示し直す
      key: ValueKey(initialItem.id),
      items: items,
      initialItemId: initialItem.id,
      itemBuilder: (_, item) => _ItemDetailView(item: item, user: user),
    );
  }
}

class _ItemDetailView extends HookConsumerWidget with PresentationMixin {
  const _ItemDetailView({required this.item, required this.user});

  final Item item;
  final User user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentGroupId = ref.watch(currentGroupProvider).value?.id;
    final joinedGroups = ref.watch(joinGroupsProvider);
    final targetGroups =
        joinedGroups.value
            ?.where((group) => group.id != currentGroupId)
            .toList() ??
        const <Group>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(item.name),
        actions: [
          EditIconButton(onPressed: () => _onEdit(context)),
          PopupMenuButton<_ItemTransferAction>(
            enabled: joinedGroups.hasValue && currentGroupId != null,
            tooltip: i18n.item.itemPage.transfer.menu,
            onSelected: (action) =>
                _onTransfer(context, ref, action, targetGroups),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _ItemTransferAction.copy,
                child: _TransferMenuItem(
                  icon: Icons.copy,
                  label: i18n.item.itemPage.transfer.copy,
                ),
              ),
              PopupMenuItem(
                value: _ItemTransferAction.move,
                child: _TransferMenuItem(
                  icon: Icons.drive_file_move,
                  label: i18n.item.itemPage.transfer.move,
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: PagePadding(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ItemImages(imageUrls: item.imageUrls),
              const Gap(8),
              _PurchaseStatus(purchaseStatus: item.purchaseStatus),
              const Gap(32),
              TextWithLabel(item.name, label: i18n.item.common.itemName),
              const Gap(16),
              TextWithLabel(
                item.wanterName,
                label: i18n.item.common.wanterName,
              ),
              const Gap(16),
              _WishRank(wishRank: item.wishRank),
              const Gap(16),
              TextWithLabel(
                item.wishSeason,
                label: i18n.item.itemPage.wishSeason.hint,
              ),
              const Gap(16),
              TextWithLabel(
                item.wishDate == null
                    ? null
                    : DateFormat.yMMMd(
                        Localizations.localeOf(context).toLanguageTag(),
                      ).format(item.wishDate!),
                label: i18n.item.common.wishDate,
              ),
              const Gap(16),
              _Urls(urls: item.urls),
              const Gap(16),
              TextWithLabel(item.memo, label: i18n.item.common.memo),
              const Gap(40),
              _PurchaseInfo(purchase: item.purchase, user: user),
              const Gap(160),
            ],
          ),
        ),
      ),
      floatingActionButton: _PurchaseFab(item: item, user: user),
    );
  }

  /// 編集押下
  ///
  /// 編集画面に遷移する
  void _onEdit(BuildContext context) =>
      ItemEditRouteData(item.id.value).go(context);

  Future<void> _onTransfer(
    BuildContext context,
    WidgetRef ref,
    _ItemTransferAction action,
    List<Group> targetGroups,
  ) async {
    final targetGroup = await ItemTransferGroupBottomSheet.show(
      context: context,
      groups: targetGroups,
    );
    if (targetGroup == null || !context.mounted) {
      return;
    }

    final messages = i18n.item.itemPage.transfer;
    await execute(
      action: () async {
        final usecase = ref.read(itemUsecaseProvider);
        switch (action) {
          case _ItemTransferAction.copy:
            await usecase.copyToGroup(item: item, targetGroup: targetGroup);
          case _ItemTransferAction.move:
            await usecase.moveToGroup(item: item, targetGroup: targetGroup);
            if (context.mounted) {
              const ItemsRouteData().go(context);
            }
        }
      },
      successMessage: switch (action) {
        _ItemTransferAction.copy => messages.copied,
        _ItemTransferAction.move => messages.moved,
      },
    );
  }
}

enum _ItemTransferAction { copy, move }

class _TransferMenuItem extends StatelessWidget {
  const _TransferMenuItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon),
      const Gap(12),
      Text(label),
    ],
  );
}

/// 購入状況
class _PurchaseStatus extends HookWidget {
  const _PurchaseStatus({required this.purchaseStatus});

  final PurchaseStatus purchaseStatus;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(purchaseStatus.iconData, color: colorScheme.primary),
        const Gap(8),
        Text(
          commonI18n.kEnum.purchaseStatus(context: purchaseStatus),
          style: textTheme.bodyLarge,
        ),
      ],
    );
  }
}

/// 欲しい度
class _WishRank extends HookWidget {
  const _WishRank({this.wishRank});

  final double? wishRank;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(i18n.item.common.wishRank, style: textTheme.labelMedium),
        RatingBar.builder(
          itemBuilder: (context, index) => const RatingIcon(),
          initialRating: wishRank ?? 0,
          // 編集不可
          ignoreGestures: true,
          onRatingUpdate: (value) {},
        ),
      ],
    );
  }
}

/// URL一覧
class _Urls extends HookWidget {
  const _Urls({this.urls});

  final List<String>? urls;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // 未設定の場合はダミー要素だけ表示
    if (urls == null || urls!.isEmpty) {
      return TextWithLabel(null, label: i18n.item.common.url);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(i18n.item.common.url, style: textTheme.labelMedium),
        ...urls!.map(
          (url) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: UrlLink(
              url: url,
              label: url,
              textStyle: const TextStyle(
                // URL表示は固定で青色
                color: Colors.blue,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 購入情報
/// ログインユーザーが子供の場合は表示しない
class _PurchaseInfo extends HookWidget {
  const _PurchaseInfo({this.purchase, required this.user});

  final Purchase? purchase;
  final User user;

  @override
  Widget build(BuildContext context) {
    final isChild = user.ageGroup == AgeGroup.child;

    // 購入情報は子供には表示しない
    if (isChild) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PurchaseInfoTitle(),
        if (purchase != null && purchase!.uid != user.id.value) ...[
          const Gap(8),
          Text(i18n.item.purchasePage.reservedByOther),
        ],
        const Gap(16),
        TextWithLabel(
          purchase?.price?.formatCurrency(
            locale: AppLocaleUtils.findDeviceLocale().languageCode,
          ),
          label: i18n.item.common.price,
        ),
        const Gap(16),
        DateTextWithLabel(
          dateTime: purchase?.planDate,
          label: i18n.item.common.purchasePlanDate,
        ),
        const Gap(16),
        DateTextWithLabel(
          dateTime: purchase?.sentAt,
          label: i18n.item.common.sentDate,
        ),
        const Gap(16),
        TextWithLabel(purchase?.buyerName, label: i18n.item.common.buyerName),
        const Gap(16),
        TextWithLabel(purchase?.memo, label: i18n.item.common.memo),
      ],
    );
  }
}

/// 購入情報のタイトル
class _PurchaseInfoTitle extends HookWidget {
  const _PurchaseInfoTitle();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final messages = i18n.item.itemPage.purchaseSection;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(messages.title, style: textTheme.titleMedium),
        Text(
          messages.message,
          style: textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// 購入/購入予定ボタン
///
/// ログインユーザーが子供の場合は表示しない
class _PurchaseFab extends HookConsumerWidget {
  const _PurchaseFab({required this.item, required this.user});

  final Item item;
  final User user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isChild = user.ageGroup == AgeGroup.child;

    // 子供と、他の人が予約している場合はボタンを非表示
    final purchase = item.purchase;
    if (isChild || (purchase != null && purchase.uid != user.id.value)) {
      return const SizedBox.shrink();
    }

    // 未予約の場合は最小限の確認で購入予定にする
    if (purchase == null) {
      return FloatingActionButton.extended(
        onPressed: () {
          // スワイプした先の場合はルートが別の欲しい物を指しているため、
          // 再読み込みで表示が戻らないようにルートを合わせる
          final router = GoRouter.of(context);
          final location = ItemRouteData(item.id.value).location;
          ReservePurchaseBottomSheet.show(
            context: context,
            ref: ref,
            item: item,
            entry: PurchaseEntry.detail,
            onReserved: () => router.go(location),
          );
        },
        icon: const Icon(Icons.add_shopping_cart),
        label: Text(i18n.item.itemPage.reserve),
      );
    }

    return FloatingActionButton.extended(
      onPressed: () => _onPurchase(context),
      icon: const Icon(Icons.shopping_bag),
      label: Text(i18n.item.itemPage.purchase),
    );
  }

  void _onPurchase(BuildContext context) =>
      PurchaseRouteData(item.id.value).go(context);
}
