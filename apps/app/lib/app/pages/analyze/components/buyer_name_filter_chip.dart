import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/analyze.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/i18n.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/user.dart';

/// 購入者名の`FilterChip`
class BuyerNameFilterChip extends HookConsumerWidget {
  const BuyerNameFilterChip({super.key});

  // 'すべて'の選択肢キー
  static const String _allKey = 'all';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 購入者名の履歴は大人だけが読めるため、子どもには出さない
    final ageGroup = ref.watch(authUserProvider).value?.ageGroup;
    if (ageGroup != AgeGroup.adult) {
      return const SizedBox.shrink();
    }

    final defaultTitle = i18n.item.common.buyerName;

    final query = ref.watch(itemAnalyzeQueryProvider);
    final selected = query.buyerName != null;

    final chip = LeadingIconInputChip(
      label: Text(
        query.buyerName ?? defaultTitle,
        overflow: TextOverflow.ellipsis,
      ),
      iconData: Icons.arrow_drop_down,
      selected: selected,
      showCheckmark: selected,
      onPressed: () async {
        final buyerNames = await ref.watch(buyerNameSuggestionProvider.future);
        if (!context.mounted) {
          return;
        }

        final actions = [
          // 選択肢に'すべて'を追加
          AlertDialogAction<String>(key: _allKey, label: commonI18n.common.all),

          // 重複を削除しているため、keyも同値を設定
          ...buyerNames.map((e) => AlertDialogAction<String>(key: e, label: e)),
        ];

        final buyerName = await showConfirmationDialog<String>(
          context: context,
          title: defaultTitle,
          // 未選択であれば、'すべて'を選択した状態がデフォルト
          initialSelectedActionKey: query.buyerName ?? _allKey,
          actions: actions,
        );

        // 入力内容に応じて状態を更新
        final notifier = ref.read(itemAnalyzeQueryProvider.notifier);
        switch (buyerName) {
          case null:
            return;
          case _allKey:
            notifier.resetBuyerName();
          default:
            notifier.changeBuyerName(buyerName);
        }
      },
    );

    // 隠す時に余白が残らないように、隣との間隔はここで持つ
    return Padding(padding: const EdgeInsets.only(right: 8), child: chip);
  }
}
