import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/item.dart';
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
      (url) => url.path == '/item' ? old.future : Future.value(titled('次')),
    );
    await input(app, urlField(), _url);

    await input(app, urlField(), 'https://example.com/next');
    old.complete(titled('古い'));
    await app.settle();

    expect(name(tester), '次');
    expect(app.metadata.aborted, [Uri.parse(_url)]);
  });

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
