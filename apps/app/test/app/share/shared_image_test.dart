import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/share.dart';

import '../../test_utils/src/incoming_share_app.dart';

/// 画像の共有から作成フォームを開き、保存することを確認する
void main() {
  setUp(() => LocaleSettings.setLocaleRaw('ja'));

  RawIncomingShare image(
    ShareApp app, {
    String text = '',
    SharedImageFailure? error,
  }) => RawIncomingShare(
    v: 1,
    kind: imageShareKind,
    id: IncomingShareId('image'),
    receivedAt: app.now,
    source: IncomingShareSource.androidSend,
    text: text,
    imagePath: error == null ? '/pending/image' : null,
    imageError: error,
  );

  Future<ShareApp> start(
    WidgetTester tester, {
    String text = '',
    SharedImageFailure? error,
    void Function(ShareApp app)? prepare,
  }) => ShareApp.start(
    tester,
    prepare: (app) {
      app.images.path = '/support/incoming_shares/image/image.png';
      app.receiver.entries.add(image(app, text: text, error: error));
      prepare?.call(app);
    },
  );

  Future<void> save(ShareApp app) async {
    await app.tester.enterText(find.byType(TextField).first, '積み木');
    await app.tester.tap(find.byType(SaveButton));
    await app.settle();
  }

  List<XFile> uploaded(ShareApp app) =>
      app.items.added.single[#uploadImages]! as List<XFile>;

  testWidgets('opens the form with the image and uploads on save', (
    tester,
  ) async {
    final app = await start(tester);

    expect(app.location, '/items/edit');
    expect(find.byType(XFileImage), findsOneWidget);
    expect(app.items.added, isEmpty);

    await save(app);

    final file = uploaded(app).single;
    expect(file.path, '/support/incoming_shares/image/image.png');
    expect(file.mimeType, 'image/png');
    expect(app.items.added.single[#urls], isEmpty);
    expect(app.shares.draft, isNull);
    expect(app.images.retained, isEmpty);
  });

  testWidgets('uses both the image and the URL', (tester) async {
    final app = await start(tester, text: 'https://example.com/item');

    await save(app);

    expect(uploaded(app), hasLength(1));
    expect(app.items.added.single[#urls], ['https://example.com/item']);
  });

  testWidgets('asks about an image when leaving and resuming', (tester) async {
    final app = await start(tester);

    await app.router.back();
    expect(find.text('共有した画像はどうしますか'), findsOneWidget);
    await app.tap('あとで続ける');
    await app.resume();

    expect(find.text('前に共有した画像が残っています'), findsOneWidget);
    await app.tap('破棄');
    expect(app.shares.draft, isNull);
    expect(app.images.retained, isEmpty);
  });

  for (final (failure, message) in [
    (SharedImageFailure.tooLarge, '画像が大きすぎます（10MB未満にしてください）'),
    (SharedImageFailure.unsupported, 'この形式の画像は追加できません'),
    (SharedImageFailure.unreadable, '画像を読み取れませんでした'),
  ]) {
    testWidgets('tells why the image is rejected: ${failure.name}', (
      tester,
    ) async {
      final app = await start(
        tester,
        prepare: (app) => app.images.result = SharedImageRejected(failure),
      );

      expect(app.location, '/items');
      expect(find.text(message), findsOneWidget);
      expect(find.text('URLがありません'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
