import 'package:flutter/foundation.dart';
import 'package:packages_application/src/common/state/app_build_config_provider.dart';
import 'package:packages_application/src/review/state/review_signal_provider.dart';
import 'package:packages_application/src/share/state/clock_provider.dart';
import 'package:packages_application/src/user/state/auth_user_provider.dart';
import 'package:packages_core/util.dart';
import 'package:packages_domain/review.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'review_usecase.g.dart';

@Riverpod(keepAlive: true)
ReviewUsecase reviewUsecase(Ref ref) => ReviewUsecase(ref);

/// ストアのレビュー依頼に関するユースケース
///
/// どの操作も、失敗を呼び出し元へ伝えない。
class ReviewUsecase {
  ReviewUsecase(this.ref);

  final Ref ref;

  static const _useEmulators = bool.fromEnvironment('useFirebaseEmulators');

  bool _requesting = false;

  DateTime get _now => ref.read(clockProvider)();

  /// 初回の起動日時を記録する
  Future<void> recordLaunch() => _guard(() async {
    final repository = ref.read(reviewPromptRepositoryProvider);
    if (repository.load() == null) {
      await repository.save(ReviewPromptState(firstRecordedAt: _now));
    }
  });

  /// 価値のある操作(ほしいものの作成、購入予定の登録)を記録する
  Future<void> recordSuccess() => _guard(() async {
    final repository = ref.read(reviewPromptRepositoryProvider);
    final state = repository.load() ?? ReviewPromptState(firstRecordedAt: _now);
    await repository.save(
      state.copyWith(successCount: state.successCount + 1),
    );
    ref.read(reviewSignalProvider.notifier).emit();
  });

  /// 条件を満たす場合にレビューを依頼する
  Future<void> requestIfEligible() async {
    // 同時に呼ばれても依頼は1回にする
    if (_requesting) {
      return;
    }
    _requesting = true;
    try {
      await _guard(_request);
    } finally {
      _requesting = false;
    }
  }

  Future<void> _request() async {
    final service = ref.read(inAppReviewServiceProvider);
    // 利用できない端末では、回数を消費しない
    if (!_isEligible() || !await service.isAvailable()) {
      return;
    }

    final repository = ref.read(reviewPromptRepositoryProvider);
    final state = repository.load();
    if (state == null) {
      return;
    }
    // 結果が分からないため、依頼する前に記録する。保存できなければ依頼しない。
    await repository.save(
      state.copyWith(
        successCount: 0,
        lastRequestedAt: _now,
        lastRequestedVersion: reviewVersionOf(
          ref.read(appBuildConfigProvider).version,
        ),
        requestCount: state.requestCount + 1,
      ),
    );
    await service.request();
  }

  bool _isEligible() {
    final state = ref.read(reviewPromptRepositoryProvider).load();
    if (state == null) {
      return false;
    }
    final config = ref.read(appBuildConfigProvider);
    return shouldRequestReview(
      state: state,
      now: _now,
      version: config.version,
      flavor: config.flavor,
      isStorePlatform:
          !kIsWeb &&
          !_useEmulators &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS),
      isAdult: ref.read(authUserProvider).value?.ageGroup == AgeGroup.adult,
    );
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      logger.w('review prompt failed: ${e.runtimeType}');
    }
  }
}
