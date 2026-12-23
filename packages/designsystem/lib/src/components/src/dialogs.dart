import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nested/nested.dart';

/// 「OK」を押しても、戻る操作でも閉じないダイアログ
class PersistentDialog extends StatelessWidget {
  const PersistentDialog({
    super.key,
    required this.message,
    required this.okLabel,
    required this.onOk,
  });

  final String message;
  final String okLabel;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: AlertDialog.adaptive(
      content: Text(message),
      actions: [_AdaptiveAction(onPressed: onOk, child: Text(okLabel))],
    ),
  );
}

/// アダプティブダイアログで利用するアクション
/// プラットフォームに応じたアダプティブレイアウトを提供
class _AdaptiveAction extends SingleChildStatelessWidget {
  const _AdaptiveAction({
    required super.child,
    required this.onPressed,
  });

  final VoidCallback? onPressed;

  @override
  Widget buildWithChild(BuildContext context, Widget? child) =>
      switch (Theme.of(context).platform) {
        TargetPlatform.android ||
        TargetPlatform.fuchsia ||
        TargetPlatform.linux ||
        TargetPlatform.windows => TextButton(
          onPressed: onPressed,
          child: child ?? const SizedBox.shrink(),
        ),
        TargetPlatform.iOS || TargetPlatform.macOS => CupertinoDialogAction(
          onPressed: onPressed,
          child: child ?? const SizedBox.shrink(),
        ),
      };
}
