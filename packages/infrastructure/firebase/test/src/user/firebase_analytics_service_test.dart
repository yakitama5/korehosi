import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/common/state/analytics_provider.dart';
import 'package:infrastructure_firebase/src/user/service/firebase_analytics_service.dart';
import 'package:packages_domain/common.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  late _FakeAnalytics analytics;

  setUp(() => analytics = _FakeAnalytics());
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  AnalyticsService service({
    bool isDebug = false,
    bool useEmulators = false,
    bool analyticsDebug = false,
    bool isWeb = false,
  }) {
    final provider = Provider<AnalyticsService>(
      (ref) => FirebaseAnalyticsService(
        ref,
        isDebug: isDebug,
        useEmulators: useEmulators,
        analyticsDebug: analyticsDebug,
        isWeb: isWeb,
        webOrigin: 'https://app.example',
      ),
    );
    final container = ProviderContainer(
      overrides: [analyticsProvider.overrideWithValue(analytics)],
    );
    addTearDown(container.dispose);
    return container.read(provider);
  }

  Future<void> sendAll(AnalyticsService target) async {
    await target.screenView(
      AnalyticsScreen.fromTemplate('/items/item/:itemId'),
    );
    await target.logEvent(const InviteOpened());
    await target.signedIn();
    await target.signedUp();
  }

  for (final (platform, name) in [
    (TargetPlatform.android, 'android'),
    (TargetPlatform.iOS, 'ios'),
  ]) {
    test('adds the platform $name to everything', () async {
      debugDefaultTargetPlatformOverride = platform;

      await sendAll(service());

      expect(analytics.sent, hasLength(4));
      for (final (_, parameters) in analytics.sent) {
        expect(parameters, {'platform': name});
      }
    });
  }

  test('sends the route template as the page location on the web', () async {
    await sendAll(service(isWeb: true));

    for (final (_, parameters) in analytics.sent) {
      expect(parameters, {
        'platform': 'web',
        'page_location': 'https://app.example/items/item/:itemId',
      });
    }
  });

  test('sends nothing on other platforms', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

    await sendAll(service());

    expect(analytics.sent, isEmpty);
  });

  for (final (name, isDebug, useEmulators) in [
    ('a debug build', true, false),
    ('the emulators', false, true),
  ]) {
    test('sends nothing with $name', () async {
      await sendAll(service(isDebug: isDebug, useEmulators: useEmulators));

      expect(analytics.sent, isEmpty);
    });

    test('sends with $name when analyticsDebug is set', () async {
      await sendAll(
        service(
          isDebug: isDebug,
          useEmulators: useEmulators,
          analyticsDebug: true,
        ),
      );

      expect(analytics.sent, hasLength(4));
    });
  }

  test('does not propagate a failure', () async {
    analytics.fail = true;

    await sendAll(service());
  });
}

class _FakeAnalytics implements FirebaseAnalytics {
  final sent = <(String, Map<String, Object>?)>[];
  bool fail = false;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (fail) {
      throw StateError('analytics');
    }
    final parameters =
        invocation.namedArguments[#parameters] as Map<String, Object>?;
    sent.add(('${invocation.memberName}', parameters));
    return Future<void>.value();
  }
}
