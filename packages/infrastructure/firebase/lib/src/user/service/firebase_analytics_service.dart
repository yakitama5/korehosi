import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:infrastructure_firebase/src/common/state/analytics_provider.dart';
import 'package:packages_core/util.dart';
import 'package:packages_domain/common.dart';
import 'package:riverpod/riverpod.dart';

typedef _Send = Future<void> Function(
  FirebaseAnalytics analytics,
  Map<String, Object> common,
);

/// Firebaseを利用したサービスの実装
class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService(
    this.ref, {
    this.isDebug = kDebugMode,
    this.useEmulators = const bool.fromEnvironment('useFirebaseEmulators'),
    this.analyticsDebug = const bool.fromEnvironment('analyticsDebug'),
    this.isWeb = kIsWeb,
    this.webOrigin,
  });

  final Ref ref;
  final bool isDebug;
  final bool useEmulators;

  /// DebugViewで確認する場合だけ、debugやemulatorでも送る
  final bool analyticsDebug;
  final bool isWeb;

  /// Webの`page_location`に使うorigin。省略時は現在のページ。
  final String? webOrigin;

  /// Webの`page_location`が実際のpath(ID入り)にならないように持つ画面
  AnalyticsScreen _screen = AnalyticsScreen.unknown;

  @override
  Future<void> screenView(AnalyticsScreen screen) {
    _screen = screen;
    return _send(
      'screen_view',
      (analytics, common) => analytics.logScreenView(
        screenName: screen.template,
        parameters: common,
      ),
    );
  }

  @override
  Future<void> logEvent(AnalyticsEvent event) => _send(
    event.name,
    (analytics, common) => analytics.logEvent(
      name: event.name,
      parameters: {...event.parameters, ...common},
    ),
  );

  @override
  Future<void> signedIn() => _send(
    'login',
    (analytics, common) => analytics.logLogin(parameters: common),
  );

  @override
  Future<void> signedUp() => _send(
    'sign_up',
    // サインアップの手順は考慮不要なので適当に設定
    (analytics, common) =>
        analytics.logSignUp(signUpMethod: 'Other', parameters: common),
  );

  /// すべての送信はここを通す。失敗は呼び出し元へ伝えない。
  Future<void> _send(String name, _Send send) async {
    if ((isDebug || useEmulators) && !analyticsDebug) {
      return;
    }
    final platform = _platform;
    if (platform == null) {
      return;
    }
    try {
      await send(ref.read(analyticsProvider), {
        'platform': platform,
        if (isWeb)
          'page_location':
              '${webOrigin ?? Uri.base.origin}'
              '${_screen == AnalyticsScreen.unknown ? '' : _screen.template}',
      });
    } on Object catch (e) {
      // 例外の文字列には送信した値が含まれうるため、型だけを残す
      logger.w('analytics $name failed: ${e.runtimeType}');
    }
  }

  String? get _platform {
    if (isWeb) {
      return 'web';
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => null,
    };
  }
}
