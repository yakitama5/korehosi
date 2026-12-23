import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:packages_application/group.dart';
import 'package:packages_designsystem/i18n.dart';

/// グループ名の入力欄 (作成・変更で共通)
DialogTextField groupNameTextField({String? initialText}) => DialogTextField(
  initialText: initialText,
  hintText: i18n.group.common.groupName,
  maxLength: groupConfig.maxNameLength,
  validator: validateGroupName,
);

/// グループ名の検証
///
/// 入力欄の`maxLength`は見た目の文字で数えるため、結合された絵文字などは
/// Rulesの上限を超え得る。ここではRulesと同じコードポイントで数える。
String? validateGroupName(String? value) {
  if (value == null || value.isEmpty) {
    return commonI18n.designsystem.validationError.required;
  }

  final max = groupConfig.maxNameLength;
  return value.runes.length > max
      ? i18n.group.common.groupNameTooLong(max: max)
      : null;
}
