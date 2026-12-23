import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/item.dart';

import '../../../test_utils/src/incoming_share_app.dart';

const _url = 'https://example.com/item';
const _title = '同じURLのほしいものがあります';

/// 作成の保存時に、同じURLの登録を知らせることを確認する
void main() {
  setUp(() => LocaleSettings.setLocaleRaw('ja'));

  Item item(String id, {String? url, String? wanterName}) => Item(
    id: ItemId(id),
    name: '登録済み$id',
    wanterName: wanterName,
    wishRank: 0,
    urls: [url ?? '$_url/#top'],
    purchaseStatus: PurchaseStatus.purchased,
    purchase: Purchase(
      id: PurchaseId('p'),
      uid: 'buyer',
      price: 12345,
      buyerName: '購入した人',
      surprise: true,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  Future<ShareApp> open(WidgetTester tester, List<Item> saved) async {
    final app = await ShareApp.start(
      tester,
      shared: [_url],
      prepare: (app) => app.items.saved.addAll(saved),
    );
    await tester.enterText(find.byType(TextField).first, '積み木');
    return app;
  }

  Future<void> save(ShareApp app) async {
    await app.tester.tap(find.byType(SaveButton));
    await app.settle();
  }

  testWidgets('warns once without purchase details', (tester) async {
    final app = await open(tester, [
      for (var i = 0; i < 5; i++) item('$i', wanterName: i == 0 ? 'たろう' : ''),
    ]);

    await save(app);

    expect(find.text(_title), findsOneWidget);
    expect(find.text('登録済み0'), findsOneWidget);
    expect(find.text('ほしい人: たろう'), findsOneWidget);
    expect(find.text('ほしい人: 未設定'), findsNWidgets(2));
    expect(find.text('ほかに2件'), findsOneWidget);
    for (final secret in ['12345', '12,345', '購入した人', '購入済', _url]) {
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining(secret),
        ),
        findsNothing,
      );
    }
    expect(app.items.added, isEmpty);

    await app.tap('このまま追加');

    expect(app.items.added, hasLength(1));
    expect(app.items.duplicateChecks, 1);
    expect(app.location, '/items');
  });

  testWidgets('goes back without saving', (tester) async {
    final app = await open(tester, [item('0')]);

    await save(app);
    await app.tap('戻る');

    expect(app.items.added, isEmpty);
    expect(app.location, '/items/edit');
    expect(app.shares.draft, isNotNull);
  });

  testWidgets('keeps the input behind the detail', (tester) async {
    final app = await open(tester, [item('0')]);
    await save(app);

    await app.tap('詳細を見る');

    expect(find.text('登録済み0'), findsWidgets);
    expect(find.text('積み木'), findsNothing);
    await app.router.back();

    expect(find.text('積み木'), findsOneWidget);
    expect(app.items.added, isEmpty);
    expect(app.shares.draft, isNotNull);
    // 画面を閉じた時に始まる、詳細のキャッシュの期限を進める
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 5));
  });

  testWidgets('does not warn for another URL', (tester) async {
    final app = await open(tester, [item('0', url: '$_url?other=1')]);

    await save(app);

    expect(app.items.added, hasLength(1));
  });

  testWidgets('ignores a second tap while checking', (tester) async {
    final response = Completer<void>();
    final app = await open(tester, []);
    app.items.beforeDuplicateResult = () => response.future;

    await tester.tap(find.byType(SaveButton));
    await tester.pump();
    await tester.tap(find.byType(SaveButton), warnIfMissed: false);
    await tester.pump();
    response.complete();
    await app.settle();

    expect(app.items.duplicateChecks, 1);
    expect(app.items.added, hasLength(1));
  });

  for (final (name, failure) in [
    ('failure', () => Future<void>.error(Exception('offline'))),
    ('timeout', () => Completer<void>().future),
  ]) {
    testWidgets('saves without a warning on $name', (tester) async {
      final app = await open(tester, [item('0')]);
      app.items.beforeDuplicateResult = failure;

      await save(app);
      await tester.pump(const Duration(seconds: 5));
      await app.settle();

      expect(find.text(_title), findsNothing);
      expect(app.items.added, hasLength(1));
    });
  }
}
