import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/extension/purchase_status_icon_extension.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:gap/gap.dart';
import 'package:packages_designsystem/i18n.dart';
import 'package:packages_domain/item.dart';

/// 一覧に表示する「ほしい人」
class ItemWanterLabel extends StatelessWidget {
  const ItemWanterLabel({super.key, required this.wanterName});

  final String? wanterName;

  @override
  Widget build(BuildContext context) {
    final name = wanterName?.trim() ?? '';
    final text = name.isEmpty ? commonI18n.common.unset : name;

    return _IconLabel(
      icon: Icons.person_outline,
      text: text,
      semanticsLabel: '${i18n.item.common.wanterName}: $text',
    );
  }
}

/// 一覧に表示する購入状況
class ItemPurchaseStatusLabel extends StatelessWidget {
  const ItemPurchaseStatusLabel({super.key, required this.purchaseStatus});

  final PurchaseStatus purchaseStatus;

  @override
  Widget build(BuildContext context) {
    final text = commonI18n.kEnum.purchaseStatus(context: purchaseStatus);

    return _IconLabel(
      icon: purchaseStatus.iconData,
      text: text,
      semanticsLabel: '${i18n.item.common.status}: $text',
    );
  }
}

/// アイコンと1行に省略するテキスト
class _IconLabel extends StatelessWidget {
  const _IconLabel({
    required this.icon,
    required this.text,
    required this.semanticsLabel,
  });

  final IconData icon;
  final String text;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(icon, size: 16),
          const Gap(4),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
