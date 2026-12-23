import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'in_app_review_service.g.dart';

/// DI用 (依存性逆転のためドメイン層に定義)
@Riverpod(keepAlive: true)
InAppReviewService inAppReviewService(Ref ref) =>
    // アプリ起動時 or テスト時に `override` することを前提に利用
    throw UnimplementedError();

/// OS公式のレビュー依頼
///
/// 表示されたか、評価されたかはアプリから分からない。
abstract interface class InAppReviewService {
  Future<bool> isAvailable();

  Future<void> request();
}
