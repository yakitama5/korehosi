import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/item_edit_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_designsystem/widgets.dart';

import '../../test_utils/src/incoming_share_app.dart';

const _url = 'https://example.com/SECRET-ID';
const _name = 'ひみつの積み木';

void main() {
  String received(String launch) =>
      'incoming_share_received '
      '{input_source: android_send, result: accepted, launch: $launch}';
  String shown(String authPath) =>
      'share_draft_shown {input_source: android_send, auth_path: $authPath}';
  String created(String source, String result) =>
      'item_create_completed {input_source: $source, result: $result}';

  List<String> shareEvents(ShareApp app) => [
    for (final line in app.analytics.log)
      if (line.startsWith('incoming_share') ||
          line.startsWith('share_draft') ||
          line.startsWith('item_create'))
        line,
  ];

  Future<void> save(ShareApp app) async {
    await app.tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            (widget.decoration?.labelText?.startsWith('ほしいものの名前') ?? false),
      ),
      _name,
    );
    await app.tester.tap(find.byType(SaveButton));
    await app.settle();
  }

  testWidgets('counts a direct share and each save attempt', (tester) async {
    final app = await ShareApp.start(tester, shared: [_url]);
    app.items.failAdd = true;
    await save(app);
    await app.resume();
    app.items.failAdd = false;
    await save(app);

    expect(shareEvents(app), [
      received('cold'),
      shown('direct'),
      created('share', 'failed'),
      created('share', 'success'),
    ]);
    for (final secret in ['example.com', 'SECRET', _name]) {
      expect(app.analytics.log.join(), isNot(contains(secret)));
    }
  });

  testWidgets('tells that sign-in and registration came first', (
    tester,
  ) async {
    final app = await ShareApp.start(
      tester,
      signedIn: false,
      registered: false,
      groupNames: ['家族', '友達'],
      shared: [_url],
    );
    await app.signIn();
    await app.register();
    await app.tap('友達');

    expect(shareEvents(app), [received('cold'), shown('after_auth')]);
  });

  testWidgets('tells that a group was selected first', (tester) async {
    final app = await ShareApp.start(tester, groupNames: ['家族', '友達']);
    await app.share(_url);
    await app.tap('友達');

    expect(shareEvents(app), [received('warm'), shown('after_group_select')]);
  });

  testWidgets('does not count a resumed draft again', (tester) async {
    final app = await ShareApp.start(tester, shared: [_url]);
    await app.router.back();
    await app.tap('あとで続ける');
    await app.resume();
    await app.tap('再開');

    expect(find.byType(ItemEditPage), findsOneWidget);
    expect(shareEvents(app), [received('cold'), shown('direct')]);
  });

  testWidgets('counts a save without a share as manual', (tester) async {
    final app = await ShareApp.start(tester, shared: [_url]);
    await save(app);
    await app.router.go('/items/edit');
    await save(app);

    expect(shareEvents(app).last, created('manual', 'success'));
  });
}
