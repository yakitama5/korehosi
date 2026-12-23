import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_shared_preferences/common.dart';
import 'package:infrastructure_shared_preferences/review.dart';
import 'package:packages_domain/review.dart';
import 'package:riverpod/riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<ReviewPromptRepository> repository(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        reviewPromptRepositoryProvider.overrideWith(
          SharedPreferencesReviewPromptRepository.new,
        ),
      ],
    );
    addTearDown(container.dispose);
    return container.read(reviewPromptRepositoryProvider);
  }

  test('saves and loads the state', () async {
    final target = await repository({});
    final state = ReviewPromptState(
      firstRecordedAt: DateTime(2026, 1, 2, 3),
      successCount: 2,
      lastRequestedAt: DateTime(2026, 3, 4),
      lastRequestedVersion: '1.1',
      requestCount: 1,
    );

    expect(target.load(), isNull);
    await target.save(state);

    expect(target.load(), state);
  });

  for (final broken in [
    '',
    'x',
    '[]',
    '{}',
    '{"firstRecordedAt":"today","successCount":0,"requestCount":0}',
  ]) {
    test('treats a broken value "$broken" as not recorded', () async {
      final target = await repository({'REVIEW_PROMPT': broken});

      expect(target.load(), isNull);
    });
  }
}
