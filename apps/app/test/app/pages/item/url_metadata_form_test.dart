import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/item.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/item.dart';

import '../../../test_utils/src/incoming_share_app.dart';

const _url = 'https://example.com/item';
const _notice = 'ページの情報から入力しました';

/// 作成フォームで、読み取った情報が入ることを確認する
void main() {
  setUp(() => LocaleSettings.setLocaleRaw('ja'));

  UrlMetadataResult titled(String title, {String? image}) =>
      UrlMetadataSuccess(UrlMetadata(title: title, imageUrl: image));

  Future<ShareApp> open(
    WidgetTester tester,
    Future<UrlMetadataResult> Function(Uri url) handler,
  ) async {
    final app = await ShareApp.start(tester);
    app.metadata.handler = handler;
    await app.router.go('/items/edit');
    await app.settle();
    return app;
  }

  Finder field(String label) => find.ancestor(
    of: find.textContaining(label),
    matching: find.byType(TextField),
  );
  Finder nameField() => field('ほしいものの名前');
  Finder urlField() => field('URL').first;
  String name(WidgetTester tester) =>
      tester.widget<TextField>(nameField()).controller!.text;

  Future<void> input(ShareApp app, Finder finder, String text) async {
    await app.tester.enterText(finder, text);
    FocusManager.instance.primaryFocus?.unfocus();
    await app.tester.pump(const Duration(milliseconds: 700));
    await app.settle();
  }

  testWidgets('fills an empty name and shows where it came from', (
    tester,
  ) async {
    final app = await open(tester, (_) async => titled('商品名'));

    await input(app, urlField(), _url);

    expect(name(tester), '商品名');
    expect(find.text(_notice), findsOneWidget);
    expect(app.metadata.requests, [Uri.parse(_url)]);
  });

  testWidgets('cuts a long title at 30 characters', (tester) async {
    final title = '👨‍👩‍👧' * 31;
    final app = await open(tester, (_) async => titled(title));

    await input(app, urlField(), _url);

    expect(name(tester), '👨‍👩‍👧' * itemConfig.maxNameLength);
  });

  testWidgets('keeps a typed name', (tester) async {
    final app = await open(tester, (_) async => titled('商品名'));
    await input(app, nameField(), '自分の名前');

    await input(app, urlField(), _url);

    expect(name(tester), '自分の名前');
    expect(find.text(_notice), findsNothing);
  });

  testWidgets('keeps a name that was typed and removed', (tester) async {
    final app = await open(tester, (_) async => titled('商品名'));
    await input(app, nameField(), 'a');
    await input(app, nameField(), '');

    await input(app, urlField(), _url);

    expect(name(tester), '');
  });

  testWidgets('does not fill the focused name', (tester) async {
    final response = Completer<UrlMetadataResult>();
    final app = await open(tester, (_) => response.future);
    await input(app, urlField(), _url);

    await tester.tap(nameField());
    await app.settle();
    response.complete(titled('商品名'));
    await app.settle();

    expect(name(tester), '');
  });

  testWidgets('follows the URL while the name is not changed', (tester) async {
    final app = await open(
      tester,
      (url) async => titled(url.path == '/item' ? '最初' : '次'),
    );
    await input(app, urlField(), _url);

    await input(app, urlField(), 'https://example.com/next');
    expect(name(tester), '次');

    await input(app, urlField(), '');
    expect(name(tester), '');
    expect(find.text(_notice), findsNothing);
  });

  testWidgets('drops the result of a changed URL', (tester) async {
    final old = Completer<UrlMetadataResult>();
    final app = await open(
      tester,
      (url) => url.path == '/item' ? old.future : Future.syncValue(titled('次')),
    );
    await input(app, urlField(), _url);

    await input(app, urlField(), 'https://example.com/next');
    old.complete(titled('古い'));
    await app.settle();

    expect(name(tester), '次');
    expect(app.metadata.aborted, [Uri.parse(_url)]);
  });

  const failedMessage = '商品情報を取得できませんでした。このまま保存できます';
  const offlineMessage = '接続できませんでした。URLを残して、あとで再試行できます';
  UrlMetadataResult error(UrlMetadataFailure failure) =>
      UrlMetadataError(failure);

  for (final (label, result, message) in [
    ('image', titled('a', image: 'https://example.invalid/a.png'),
        '商品情報を取得しました'),
    ('no image', titled('a'), '画像は見つかりませんでした'),
    ('timeout', error(UrlMetadataFailure.timeout), failedMessage),
    ('failed', error(UrlMetadataFailure.failed), failedMessage),
    ('unsupported', error(UrlMetadataFailure.unsupported), failedMessage),
    ('offline', error(UrlMetadataFailure.offline), offlineMessage),
  ]) {
    testWidgets('shows the status: $label', (tester) async {
      final response = Completer<UrlMetadataResult>();
      final app = await open(tester, (_) => response.future);
      await input(app, urlField(), _url);
      expect(find.text('商品情報を取得中'), findsOneWidget);

      response.complete(result);
      await app.settle();

      expect(find.text('商品情報を取得中'), findsNothing);
      expect(find.text(message), findsOneWidget);
    });
  }

  testWidgets('retries and ignores the earlier result', (tester) async {
    var count = 0;
    final app = await open(
      tester,
      (_) async => ++count == 1
          ? error(UrlMetadataFailure.timeout)
          : titled('商品名'),
    );
    await input(app, urlField(), _url);

    await app.tap('再試行');

    expect(name(tester), '商品名');
    expect(app.metadata.requests, hasLength(2));
    expect(find.text('再試行'), findsNothing);
  });

  testWidgets('moves to manual input when offline', (tester) async {
    final app = await open(
      tester,
      (_) async => error(UrlMetadataFailure.offline),
    );
    await input(app, urlField(), _url);

    await app.tap('手入力する');

    expect(find.text(offlineMessage), findsNothing);
    expect(
      tester.widget<TextField>(nameField()).focusNode!.hasFocus,
      isTrue,
    );
  });

  testWidgets('saves without waiting for the page', (tester) async {
    final response = Completer<UrlMetadataResult>();
    // 共有から開くと、追加先のグループが選ばれる
    final app = await ShareApp.start(
      tester,
      shared: [_url],
      prepare: (app) => app.metadata.handler = (_) => response.future,
    );
    expect(find.text('商品情報を取得中'), findsOneWidget);
    await input(app, nameField(), '自分の名前');

    await tester.tap(find.byType(SaveButton));
    await app.settle();

    expect(app.items.added.single[#urls], [_url]);
    expect(app.location, '/items');
    // 画面を閉じた後に届いても、何も起きない
    expect(app.metadata.aborted, [Uri.parse(_url)]);
    response.complete(titled('商品名'));
    await app.settle();
    expect(tester.takeException(), isNull);
  });

  for (final locale in ['ja', 'en']) {
    testWidgets('fits a narrow screen with large text: $locale', (
      tester,
    ) async {
      unawaited(LocaleSettings.setLocaleRaw(locale));
      final app = await open(
        tester,
        (_) async => error(UrlMetadataFailure.offline),
      );
      tester.view
        ..physicalSize = const Size(320, 4000)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await app.settle();

      await input(app, urlField(), _url);

      expect(
        find.text(i18n.item.itemEditPage.metadata.offline),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('does not upload by reading a page', (tester) async {
    final app = await open(
      tester,
      (_) async => titled('商品名', image: 'https://example.invalid/a.png'),
    );

    await input(app, urlField(), _url);

    // Storageは差し替えていないため、呼ぶと失敗する
    expect(app.items.added, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
