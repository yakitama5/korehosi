import 'package:packages_domain/common.dart';
import 'package:packages_domain/review.dart';
import 'package:test/test.dart';
import 'package:version/version.dart';

void main() {
  final now = DateTime(2026, 12);
  Duration days(int value) => Duration(days: value);

  bool check({
    int age = 7,
    int successCount = 3,
    int requestCount = 0,
    int? sinceLast,
    String lastVersion = '1.0',
    String version = '1.1.0',
    Flavor flavor = Flavor.prod,
    bool isStorePlatform = true,
    bool isAdult = true,
  }) => shouldRequestReview(
    state: ReviewPromptState(
      firstRecordedAt: now.subtract(days(age)),
      successCount: successCount,
      requestCount: requestCount,
      lastRequestedAt: sinceLast == null ? null : now.subtract(days(sinceLast)),
      lastRequestedVersion: sinceLast == null ? null : lastVersion,
    ),
    now: now,
    version: Version.parse(version),
    flavor: flavor,
    isStorePlatform: isStorePlatform,
    isAdult: isAdult,
  );

  final cases = <String, (bool, bool)>{
    'all conditions met': (check(), true),
    '6 days after the first record': (check(age: 6), false),
    '2 successes': (check(successCount: 2), false),
    '179 days after the last request': (
      check(requestCount: 1, sinceLast: 179),
      false,
    ),
    '180 days after the last request': (
      check(requestCount: 1, sinceLast: 180),
      true,
    ),
    'the same version': (
      check(requestCount: 1, sinceLast: 200, lastVersion: '1.1'),
      false,
    ),
    'only the patch differs': (
      check(
        requestCount: 1,
        sinceLast: 200,
        lastVersion: '1.1',
        version: '1.1.9',
      ),
      false,
    ),
    'the major differs': (
      check(requestCount: 1, sinceLast: 200, version: '2.0.0'),
      true,
    ),
    'asked twice': (check(requestCount: 2, sinceLast: 900), false),
    'a child': (check(isAdult: false), false),
    'the web or a desktop': (check(isStorePlatform: false), false),
    'the dev flavor': (check(flavor: Flavor.dev), false),
    'the clock went back before the first record': (check(age: -1), false),
    'the clock went back before the last request': (
      check(requestCount: 1, sinceLast: -1),
      false,
    ),
  };

  for (final MapEntry(key: name, value: (actual, expected)) in cases.entries) {
    test(name, () => expect(actual, expected));
  }
}
