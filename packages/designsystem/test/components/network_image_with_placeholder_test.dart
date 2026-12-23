import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_designsystem/widgets.dart';

class _FailingCacheManager implements BaseCacheManager {
  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool? withProgress,
  }) => Stream.error(Exception('failed: $url'));

  @override
  Future<void> removeFile(String key) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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

  testWidgets('does not report a broken image from the widget', (tester) async {
    final previous = CachedNetworkImageProvider.defaultCacheManager;
    CachedNetworkImageProvider.defaultCacheManager = _FailingCacheManager();
    addTearDown(
      () => CachedNetworkImageProvider.defaultCacheManager = previous,
    );
    final reported = <FlutterErrorDetails>[];
    final onError = FlutterError.onError;
    FlutterError.onError = reported.add;
    addTearDown(() => FlutterError.onError = onError);

    await tester.pumpWidget(
      const MaterialApp(
        home: NetworkImageWithPlaceholder(
          imageUrl: 'https://example.invalid/broken.png',
          width: 100,
          height: 100,
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    FlutterError.onError = onError;

    expect(reported, isEmpty);
  });
}
