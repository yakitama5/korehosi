import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_designsystem/widgets.dart';

void main() {
  testWidgets('does not report a failed image with its URL', (tester) async {
    // キャッシュの保存先だけを用意する。通信はテスト環境が400を返す。
    final directory = Directory.systemTemp.createTempSync();
    addTearDown(() => directory.deleteSync(recursive: true));
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => directory.path,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    const url = 'https://example.com/SECRET-ID.png';
    await tester.pumpWidget(
      const MaterialApp(home: SizedBox.shrink()),
    );
    const target = NetworkImageWithPlaceholder(
      imageUrl: url,
      height: 100,
      width: 100,
    );
    final widget =
        (target.build(
              tester.element(find.byType(SizedBox)),
            ) as Semantics).child!
            as CachedNetworkImage;
    expect(widget.errorWidget, isNotNull);

    final reported = <FlutterErrorDetails>[];
    final original = FlutterError.onError;
    FlutterError.onError = reported.add;
    try {
      // releaseの`Image`と同じく、`onError`の無いlistenerだけで読み込む
      await tester.runAsync(() async {
        CachedNetworkImageProvider(url, errorListener: widget.errorListener)
            .resolve(ImageConfiguration.empty)
            .addListener(ImageStreamListener((_, _) {}));
        await Future<void>.delayed(const Duration(seconds: 1));
      });
    } finally {
      FlutterError.onError = original;
    }

    expect(reported, isEmpty);
  });
}
