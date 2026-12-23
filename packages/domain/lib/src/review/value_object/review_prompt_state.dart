import 'package:freezed_annotation/freezed_annotation.dart';

part 'review_prompt_state.freezed.dart';

/// レビュー依頼を判断するための記録
@freezed
abstract class ReviewPromptState with _$ReviewPromptState {
  const factory ReviewPromptState({
    required DateTime firstRecordedAt,

    /// 前回の依頼以降の、価値のある操作の回数
    @Default(0) int successCount,
    DateTime? lastRequestedAt,

    /// 前回依頼した版(major.minor)
    String? lastRequestedVersion,
    @Default(0) int requestCount,
  }) = _ReviewPromptState;
}
