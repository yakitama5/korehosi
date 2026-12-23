import 'dart:convert';

import 'package:infrastructure_shared_preferences/src/common/enum/preferences.dart';
import 'package:infrastructure_shared_preferences/src/common/state/shared_preferences_provider.dart';
import 'package:packages_domain/review.dart';
import 'package:riverpod/riverpod.dart';

/// レビュー依頼の記録を、1つのキーにJSONで保存する
class SharedPreferencesReviewPromptRepository
    implements ReviewPromptRepository {
  const SharedPreferencesReviewPromptRepository(this.ref);

  final Ref ref;

  @override
  ReviewPromptState? load() {
    final value = ref
        .read(sharedPreferencesProvider)
        .getString(Preferences.reviewPrompt.key);
    if (value == null) {
      return null;
    }
    try {
      final json = jsonDecode(value) as Map<String, dynamic>;
      final lastRequestedAt = json['lastRequestedAt'] as String?;
      return ReviewPromptState(
        firstRecordedAt: DateTime.parse(json['firstRecordedAt'] as String),
        successCount: json['successCount'] as int,
        lastRequestedAt: lastRequestedAt == null
            ? null
            : DateTime.parse(lastRequestedAt),
        lastRequestedVersion: json['lastRequestedVersion'] as String?,
        requestCount: json['requestCount'] as int,
      );
    } on Object catch (_) {
      // 壊れた値は未記録として作り直す
      return null;
    }
  }

  @override
  Future<void> save(ReviewPromptState state) async {
    final saved = await ref
        .read(sharedPreferencesProvider)
        .setString(
          Preferences.reviewPrompt.key,
          jsonEncode({
            'firstRecordedAt': state.firstRecordedAt.toIso8601String(),
            'successCount': state.successCount,
            'lastRequestedAt': state.lastRequestedAt?.toIso8601String(),
            'lastRequestedVersion': state.lastRequestedVersion,
            'requestCount': state.requestCount,
          }),
        );
    if (!saved) {
      throw StateError('Failed to save the review prompt state');
    }
  }
}
