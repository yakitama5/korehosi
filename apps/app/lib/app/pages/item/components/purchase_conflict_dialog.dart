import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/src/routes_data.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';

/// 他の人の購入予約と競合した場合の案内を表示する
///
/// 選択した画面へ遷移するため、呼び出し元の入力内容は破棄される
Future<void> showPurchaseConflictDialog({
  required BuildContext context,
  required WidgetRef ref,
  required ItemId itemId,
}) async {
  final itemUsecase = ref.read(itemUsecaseProvider);
  // Providerを無効化すると呼び出し元の画面が作り直されるため、直接取得する
  final latest = await _fetchLatest(ref, itemId);
  if (!context.mounted) {
    return;
  }

  final messages = i18n.item.purchaseConflict;
  final choice = await showAlertDialog<_Choice>(
    context: context,
    title: messages.title,
    message: latest.message,
    barrierDismissible: false,
    canPop: false,
    actions: [
      AlertDialogAction(key: _Choice.list, label: messages.backToList),
      if (!latest.deleted)
        AlertDialogAction(
          key: _Choice.detail,
          label: messages.showDetail,
          isDefaultAction: true,
        ),
    ],
  );
  if (choice == null || !context.mounted) {
    return;
  }

  switch (choice) {
    case _Choice.detail:
      ItemRouteData(itemId.value).go(context);
    case _Choice.list:
      const ItemsRouteData().go(context);
  }
  itemUsecase.refreshItemProviders();
}

enum _Choice { detail, list }

typedef _Latest = ({String message, bool deleted});

/// 最新の欲しいものと購入情報から案内文を組み立てる
Future<_Latest> _fetchLatest(WidgetRef ref, ItemId itemId) async {
  final messages = i18n.item.purchaseConflict;
  try {
    final groupId = await ref.read(
      currentGroupProvider.selectAsync((group) => group?.id),
    );
    final user = await ref.read(authUserProvider.future);
    final item = await ref
        .read(itemUsecaseProvider)
        .fetch(groupId: groupId, itemId: itemId, ageGroup: user!.ageGroup);
    if (item == null) {
      return (message: messages.deleted, deleted: true);
    }

    final purchase = item.purchase;
    if (purchase == null) {
      return (message: messages.changed, deleted: false);
    }
    // 通信断の後の再試行や、本人の別の端末で登録していた場合
    if (purchase.uid == user.id.value) {
      return (message: messages.reservedByYou, deleted: false);
    }

    final name = await _buyerName(ref, groupId!, purchase);
    return (
      message: name == null
          ? messages.reserved
          : messages.reservedBy(name: name),
      deleted: false,
    );
  } on Exception {
    return (message: messages.unknown, deleted: false);
  }
}

/// 購入者の名前。入力がなければ予約した参加者の名前を利用する
Future<String?> _buyerName(
  WidgetRef ref,
  GroupId groupId,
  Purchase purchase,
) async {
  final buyerName = purchase.buyerName?.trim();
  if (buyerName != null && buyerName.isNotEmpty) {
    return buyerName;
  }

  // 購読していないStreamは停止するため、取得するまで購読する
  final members = ref.listenManual(
    groupJoinUsersProvider(groupId: groupId).future,
    (_, _) {},
  );
  try {
    final users = await members.read();
    return users
        .where((user) => user.id.value == purchase.uid)
        .firstOrNull
        ?.name;
  } on Exception {
    return null;
  } finally {
    members.close();
  }
}
