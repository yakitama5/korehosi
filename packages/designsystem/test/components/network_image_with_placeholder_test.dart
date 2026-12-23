import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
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
  testWidgets('does not report a broken image with its URL', (tester) async {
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
