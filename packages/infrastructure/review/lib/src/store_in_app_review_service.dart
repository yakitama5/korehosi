import 'package:in_app_review/in_app_review.dart';
import 'package:packages_domain/review.dart';
import 'package:riverpod/riverpod.dart';

/// StoreKit / Play In-App Reviewを使う実装
class StoreInAppReviewService implements InAppReviewService {
  const StoreInAppReviewService(this.ref);

  final Ref ref;

  @override
  Future<bool> isAvailable() => InAppReview.instance.isAvailable();

  @override
  Future<void> request() => InAppReview.instance.requestReview();
}
