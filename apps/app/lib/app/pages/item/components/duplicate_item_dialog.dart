import 'package:flutter/material.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:packages_domain/item.dart';

/// 表示する件数の上限
const _maxEntries = 3;

sealed class DuplicateItemAction {
  const DuplicateItemAction();
}

final class AddDuplicateItem extends DuplicateItemAction {
  const AddDuplicateItem();
}

final class ShowDuplicateItem extends DuplicateItemAction {
  const ShowDuplicateItem(this.itemId);

  final ItemId itemId;
}

/// 同じURLのほしい物があることを伝える。閉じた場合は`null`(登録しない)。
///
/// サプライズが分からないように、購入の状況・価格・購入者は表示しない。
Future<DuplicateItemAction?> showDuplicateItemDialog(
  BuildContext context, {
  required List<Item> items,
}) {
  final messages = i18n.item.duplicate;
  final rest = items.length - _maxEntries;

  return showDialog<DuplicateItemAction>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(messages.title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in items.take(_maxEntries))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item.name),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    messages.wanter(
                      name: (item.wanterName?.isEmpty ?? true)
                          ? messages.unset
                          : item.wanterName!,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pop(ShowDuplicateItem(item.id)),
                    child: Text(messages.showDetail),
                  ),
                ],
              ),
            ),
          if (rest > 0) Text(messages.rest(count: rest)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(messages.back),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(const AddDuplicateItem()),
          child: Text(messages.add),
        ),
      ],
    ),
  );
}
