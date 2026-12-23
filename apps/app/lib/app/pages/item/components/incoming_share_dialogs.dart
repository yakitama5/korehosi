import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/i18n/strings.g.dart';

/// 共有から始めた作成を中断するときの選択
enum ShareLeaveAction { later, discard, back }

/// 共有したURLを残すかを尋ねる。閉じた場合はnull。
///
/// [canReturn]は、編集に戻れる場合に指定する。
Future<ShareLeaveAction?> showShareLeaveDialog(
  BuildContext context, {
  bool canReturn = true,
}) {
  final messages = i18n.item.incomingShare.leave;
  return showAlertDialog<ShareLeaveAction>(
    context: context,
    title: messages.title,
    message: messages.message,
    actions: [
      AlertDialogAction(key: ShareLeaveAction.later, label: messages.later),
      AlertDialogAction(
        key: ShareLeaveAction.discard,
        label: messages.discard,
        isDestructiveAction: true,
      ),
      if (canReturn)
        AlertDialogAction(key: ShareLeaveAction.back, label: messages.back),
    ],
  );
}

/// 保持している下書きの扱いの選択
enum ShareResumeAction { resume, discard, close }

/// 保持している下書きを再開するかを尋ねる
///
/// 共有されたURLはhostだけを表示する。
Future<ShareResumeAction?> showShareResumeDialog(
  BuildContext context, {
  required String host,
}) {
  final messages = i18n.item.incomingShare.resume;
  return showAlertDialog<ShareResumeAction>(
    context: context,
    title: messages.title,
    message: messages.message(host: host),
    actions: [
      AlertDialogAction(
        key: ShareResumeAction.resume,
        label: messages.resume,
      ),
      AlertDialogAction(
        key: ShareResumeAction.discard,
        label: messages.discard,
        isDestructiveAction: true,
      ),
      AlertDialogAction(key: ShareResumeAction.close, label: messages.close),
    ],
  );
}
