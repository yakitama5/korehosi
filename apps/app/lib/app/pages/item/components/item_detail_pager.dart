import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// 横スワイプで検索結果内の前後の欲しいものを表示する。
class ItemDetailPager extends HookWidget {
  const ItemDetailPager({
    super.key,
    required this.itemCount,
    required this.initialIndex,
    required this.itemBuilder,
  });

  final int itemCount;
  final int initialIndex;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    final controller = usePageController(initialPage: initialIndex);

    return PageView.builder(
      controller: controller,
      // 前後の1件を先に作り、次のページを読み込んでおく
      allowImplicitScrolling: true,
      itemCount: itemCount,
      itemBuilder: itemBuilder,
    );
  }
}
