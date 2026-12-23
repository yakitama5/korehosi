import 'package:version/version.dart';

import '../common/value_object/flavor.dart';
import 'value_object/review_prompt_state.dart';

const _minimumAge = Duration(days: 7);
const _minimumSuccessCount = 3;
const _minimumInterval = Duration(days: 180);
const _maximumRequestCount = 2;

/// 依頼の間隔を判定するための版
String reviewVersionOf(Version version) => '${version.major}.${version.minor}';

/// レビューを依頼してよいか
///
/// 端末の時計が戻った場合は経過時間が負になり、依頼しない。
bool shouldRequestReview({
  required ReviewPromptState state,
  required DateTime now,
  required Version version,
  required Flavor flavor,
  required bool isStorePlatform,
  required bool isAdult,
}) {
  if (flavor != Flavor.prod || !isStorePlatform || !isAdult) {
    return false;
  }
  if (now.difference(state.firstRecordedAt) < _minimumAge ||
      state.successCount < _minimumSuccessCount ||
      state.requestCount >= _maximumRequestCount) {
    return false;
  }
  final lastRequestedAt = state.lastRequestedAt;
  return lastRequestedAt == null ||
      (state.lastRequestedVersion != reviewVersionOf(version) &&
          now.difference(lastRequestedAt) >= _minimumInterval);
}
