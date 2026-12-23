import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/common.dart';
import 'package:packages_application/item.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/item.dart';
import 'package:riverpod/riverpod.dart';

import '../../test_utils/recording_analytics_service.dart';

void main() {
  final url = Uri.parse('https://example.com/item');
  late RecordingAnalyticsService analytics;
  late _FakeService service;
  late DateTime now;
  late UrlMetadataUsecase usecase;

  setUp(() {
    analytics = RecordingAnalyticsService();
    service = _FakeService();
    now = DateTime(2026, 12, 23);
    final container = ProviderContainer(
      overrides: [
        analyticsServiceProvider.overrideWithValue(analytics),
        urlMetadataServiceProvider.overrideWithValue(service),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    usecase = container.read(urlMetadataUsecaseProvider);
  });

  String log(String result, String bucket) =>
      'metadata_fetch_result {result: $result, duration_bucket: $bucket}';

  const image = 'https://example.com/item.png';
  for (final (name, result, expected) in <(String, UrlMetadataResult, String)>[
    (
      'title and image',
      const UrlMetadataSuccess(UrlMetadata(title: '積み木', imageUrl: image)),
      'success',
    ),
    ('title', const UrlMetadataSuccess(UrlMetadata(title: '積')), 'partial'),
    (
      'image',
      const UrlMetadataSuccess(UrlMetadata(imageUrl: image)),
      'partial',
    ),
    ('nothing', const UrlMetadataSuccess(UrlMetadata()), 'failed'),
    (
      'timeout',
      const UrlMetadataError(UrlMetadataFailure.timeout),
      'timeout',
    ),
    ('offline', const UrlMetadataError(UrlMetadataFailure.offline), 'failed'),
    (
      'unsupported',
      const UrlMetadataError(UrlMetadataFailure.unsupported),
      'failed',
    ),
  ]) {
    test('counts one fetch: $name', () async {
      service.handler = () async {
        now = now.add(const Duration(seconds: 3));
        return result;
      };

      await usecase.fetch(url);

      expect(analytics.log, [log(expected, '3_10s')]);
    });
  }

  test('counts an unexpected error as failed and rethrows it', () async {
    service.handler = () async => throw StateError('broken');

    await expectLater(usecase.fetch(url), throwsStateError);

    expect(analytics.log, [log('failed', 'lt_1s')]);
  });

  test('does not count an aborted fetch', () async {
    final abort = Completer<void>();
    final response = Completer<UrlMetadataResult>();
    service.handler = () => response.future;
    final fetch = usecase.fetch(url, abortTrigger: abort.future);

    abort.complete();
    await Future<void>.delayed(Duration.zero);
    response.complete(const UrlMetadataError(UrlMetadataFailure.failed));
    await fetch;

    expect(analytics.events, isEmpty);
  });
}

class _FakeService implements UrlMetadataService {
  late Future<UrlMetadataResult> Function() handler;

  @override
  Future<UrlMetadataResult> fetch(Uri url, {Future<void>? abortTrigger}) =>
      handler();
}
