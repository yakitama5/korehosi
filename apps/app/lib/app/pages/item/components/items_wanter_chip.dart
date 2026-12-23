import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/item.dart';
import 'package:packages_designsystem/i18n.dart';
import 'package:packages_designsystem/widgets.dart';

/// ほしい人の選択肢
///
/// 名前と衝突しないように、文字列ではなくrecordをキーにする
typedef _WanterKey = ({String? name, bool unset});

const _WanterKey _all = (name: null, unset: false);
const _WanterKey _unset = (name: null, unset: true);

/// ほしい人で絞り込むための`ActionChip`
class ItemsWanterChip extends HookConsumerWidget with PresentationMixin {
  const ItemsWanterChip({super.key});

  static const double _maxLabelWidth = 200;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (wanterName, onlyUnsetWanter) = ref.watch(
      itemsSearchQueryProvider.select(
        (query) => (query.wanterName, query.onlyUnsetWanter),
      ),
    );
    // 候補の読込中に押しても、ダイアログを重ねない
    final opening = useRef(false);

    final messages = i18n.item.itemsPage;
    final label = switch (wanterName) {
      final name? => messages.wanterFilterFormat(name: name),
      null when onlyUnsetWanter => messages.wanterFilterFormat(
        name: commonI18n.common.unset,
      ),
      null => i18n.item.common.wanterName,
    };

    return LeadingIconInputChip(
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxLabelWidth),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      iconData: Icons.arrow_drop_down,
      selected: wanterName != null || onlyUnsetWanter,
      showCheckmark: false,
      onPressed: () async {
        if (opening.value) {
          return;
        }
        opening.value = true;
        try {
          await _select(context, ref, (
            name: wanterName,
            unset: onlyUnsetWanter,
          ));
        } finally {
          opening.value = false;
        }
      },
    );
  }

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    _WanterKey current,
  ) async {
    List<String>? suggestions;
    await execute(
      action: () async {
        // 候補は押下時に読み込むため、取得するまで購読する
        final subscription = ref.listenManual(
          wanterNameSuggestionProvider.future,
          (_, _) {},
        );
        try {
          suggestions = await subscription.read();
        } finally {
          subscription.close();
        }
      },
    );
    final names = suggestions;
    if (names == null || !context.mounted) {
      return;
    }

    final selected = await showConfirmationDialog<_WanterKey>(
      context: context,
      title: i18n.item.common.wanterName,
      initialSelectedActionKey: current,
      actions: [
        AlertDialogAction(key: _all, label: commonI18n.common.all),
        AlertDialogAction(key: _unset, label: commonI18n.common.unset),
        for (final name in _distinctNames(names, selected: current.name))
          AlertDialogAction(key: (name: name, unset: false), label: name),
      ],
    );
    if (selected == null || !context.mounted) {
      return;
    }

    final notifier = ref.read(itemsSearchQueryProvider.notifier);
    switch (selected) {
      case (name: final name?, unset: _):
        notifier.changeWanterName(name);
      case (name: null, unset: true):
        notifier.selectUnsetWanter();
      case (name: null, unset: false):
        notifier.resetWanter();
    }
  }

  /// 検索で同じ扱いになる名前をまとめた候補
  Iterable<String> _distinctNames(List<String> names, {String? selected}) {
    String key(String name) => name.replaceAll('　', ' ');
    final distinct = <String, String>{};
    for (final name in names) {
      // 保存時と同じく前後の空白を除く
      final trimmed = name.trim();
      if (trimmed.isNotEmpty) {
        distinct.putIfAbsent(key(trimmed), () => trimmed);
      }
    }
    // 候補から消えた名前を選択中の場合も選べるようにする
    if (selected != null) {
      distinct[key(selected)] = selected;
    }

    return distinct.values;
  }
}
