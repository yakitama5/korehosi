import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../value_object/analytics_event.dart';
import '../value_object/analytics_screen.dart';

part 'analytics_service.g.dart';

/// DI用 (依存性逆転のためドメイン層に定義)
@Riverpod(keepAlive: true)
AnalyticsService analyticsService(Ref ref) =>
    // アプリ起動時 or テスト時に `override` することを前提に利用
    throw UnimplementedError();

/// 分析に関するサービス
abstract class AnalyticsService {
  /// 画面遷移
  Future<void> screenView(AnalyticsScreen screen);

  /// 改善指標のイベント
  Future<void> logEvent(AnalyticsEvent event);

  /// サインアップ
  Future<void> signedUp();

  /// サインイン
  Future<void> signedIn();
}
