import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/purchase_conflict_dialog.dart';
import 'package:flutter_app/app/routes/src/routes_data.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/extension.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/item.dart';

enum _Result { reserved, conflict, detail }

/// 最小限の確認で購入予定を登録するBottomSheet
class ReservePurchaseBottomSheet extends HookConsumerWidget {
  const ReservePurchaseBottomSheet({
    super.key,
    required this.item,
    required this.entry,
  });

  final Item item;

  /// シートを開いた場所(計測用)
  final PurchaseEntry entry;

  /// シートを表示し、結果に応じた案内や遷移を行う
  static Future<void> show({
    required BuildContext context,
    required WidgetRef ref,
    required Item item,
    required PurchaseEntry entry,
    VoidCallback? onReserved,
  }) async {
    final result = await showModalBottomSheet<_Result>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      // ドラッグ操作は送信中でも閉じてしまうため無効にする
      enableDrag: false,
      builder: (_) => ReservePurchaseBottomSheet(item: item, entry: entry),
    );
    // 登録できた場合は、呼び出し元が作り直されていても通知する
    if (result == _Result.reserved) {
      SnackBarManager.showInfoSnackBar(i18n.item.reserveSheet.success);
      onReserved?.call();
      return;
    }
    if (!context.mounted) {
      return;
    }

    switch (result) {
      case _Result.conflict:
        await showPurchaseConflictDialog(
          context: context,
          ref: ref,
          itemId: item.id,
        );
      case _Result.detail:
        PurchaseRouteData(item.id.value).go(context);
      case _Result.reserved:
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider).value;
    final surprise = useState(true);
    final sending = useState(false);
    final error = useState<String?>(null);
    final theme = Theme.of(context);
    final messages = i18n.item.reserveSheet;
    final surpriseMessages = i18n.item.purchasePage.surprise;

    Future<void> reserve() async {
      // 再描画前の連打も無視できるように、待機の前に判定する
      if (sending.value) {
        return;
      }
      sending.value = true;
      error.value = null;

      final navigator = Navigator.of(context);
      var closed = false;
      void close(_Result result) {
        if (context.mounted) {
          closed = true;
          navigator.pop(result);
        }
      }

      try {
        await ref
            .read(purchaseUsecaseProvider)
            .add(
              itemId: item.id,
              buyerName: user?.name,
              surprise: surprise.value,
              entry: entry,
            );
        close(_Result.reserved);
      } on Exception catch (e) {
        if (e is BusinessException &&
            e.exceptionType == BusinessExceptionType.purchaseAlreadyReserved) {
          close(_Result.conflict);
        } else if (context.mounted) {
          error.value = e.errorMessage;
        }
      } finally {
        // `Error`の場合も含め、シートを閉じられる状態に戻す
        if (!closed && context.mounted) {
          sending.value = false;
        }
      }
    }

    return PopScope(
      canPop: !sending.value,
      child: SingleChildScrollView(
        child: BottomSheetColumn(
          title: BottomSheetTitleText(i18n.item.itemPage.reserve),
          children: [
            ListTile(
              title: Text(i18n.item.common.itemName),
              subtitle: Text(item.name),
            ),
            ListTile(
              title: Text(i18n.item.common.buyerName),
              subtitle: Text(user.dispName),
            ),
            SwitchListTile.adaptive(
              value: surprise.value,
              onChanged: sending.value
                  ? null
                  : (value) => surprise.value = value,
              title: Text(surpriseMessages.label),
              subtitle: Text(surpriseMessages.caption),
            ),
            if (error.value case final message?)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  message,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const Gap(8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: OverflowBar(
                spacing: 8,
                overflowAlignment: OverflowBarAlignment.end,
                children: [
                  TextButton(
                    onPressed: sending.value
                        ? null
                        : () => Navigator.of(context).pop(_Result.detail),
                    child: Text(messages.detail),
                  ),
                  FilledButton(
                    onPressed: sending.value || user == null ? null : reserve,
                    child: sending.value
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(i18n.item.itemPage.reserve),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
