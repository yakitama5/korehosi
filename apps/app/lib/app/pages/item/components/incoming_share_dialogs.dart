import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/i18n/strings.g.dart';

/// 共有から始めた作成を中断するときの選択
enum ShareLeaveAction { later, discard, back }

/// 共有した内容を残すかを尋ねる。閉じた場合はnull。
///
/// [canReturn]は、編集に戻れる場合に指定する。[imageOnly]はURLがない場合。
Future<ShareLeaveAction?> showShareLeaveDialog(
  BuildContext context, {
  bool canReturn = true,
  bool imageOnly = false,
}) {
  final messages = i18n.item.incomingShare.leave;
  return showAlertDialog<ShareLeaveAction>(
    context: context,
    title: imageOnly ? messages.imageTitle : messages.title,
    message: imageOnly ? messages.imageMessage : messages.message,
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
/// 共有されたURLはhostだけを表示する。画像だけの場合は[host]がnull。
Future<ShareResumeAction?> showShareResumeDialog(
  BuildContext context, {
  required String? host,
}) {
  final messages = i18n.item.incomingShare.resume;
  return showAlertDialog<ShareResumeAction>(
    context: context,
    title: host == null ? messages.imageTitle : messages.title,
    message: host == null ? null : messages.message(host: host),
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
