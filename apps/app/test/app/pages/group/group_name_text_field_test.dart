import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/group/components/group_name_text_field.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/group.dart';
import 'package:packages_designsystem/i18n.dart';

const _family = '👨‍👩‍👧';

void main() {
  final tooLong = i18n.group.common.groupNameTooLong(max: 40);

  // 値を変える時は firestore.rules の isValidGroupName も揃える
  test('limits the name to 40 code points like the Rules', () {
    expect(groupConfig.maxNameLength, 40);
    expect(validateGroupName('x'), isNull);
    expect(validateGroupName('x' * 40), isNull);
    expect(validateGroupName('x' * 41), tooLong);
    expect(validateGroupName('😀' * 40), isNull);
    expect(validateGroupName('😀' * 41), tooLong);
    // 5コードポイントで1文字に見える
    expect(validateGroupName(_family * 8), isNull);
    expect(validateGroupName(_family * 9), tooLong);
  });

  test('requires a name', () {
    final required = commonI18n.designsystem.validationError.required;
    expect(validateGroupName(null), required);
    expect(validateGroupName(''), required);
  });

  Future<List<List<String>?>> open(WidgetTester tester, String? initial) async {
    final results = <List<String>?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await showTextInputDialog(
                context: context,
                textFields: [groupNameTextField(initialText: initial)],
                okLabel: 'save',
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  testWidgets('stops typing at the limit and saves', (tester) async {
    final results = await open(tester, null);

    await tester.enterText(find.byType(TextFormField), 'x' * 41);
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();

    expect(results.single, ['x' * 40]);
  });

  testWidgets('keeps an existing long name until it is shortened', (
    tester,
  ) async {
    final results = await open(tester, 'x' * 45);

    expect(find.text('x' * 45), findsOneWidget);
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(find.text(tooLong), findsOneWidget);
    expect(results, isEmpty);

    await tester.enterText(find.byType(TextFormField), 'x' * 40);
    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(results.single, ['x' * 40]);
  });
}
