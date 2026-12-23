import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/common.dart';
import 'package:packages_application/user.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/review.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';
import 'package:version/version.dart';

void main() {
  late _FakeRepository repository;
  late _FakeService service;
  late DateTime now;
  late Flavor flavor;
  late AgeGroup ageGroup;

  setUp(() {
    now = DateTime(2026, 6);
    flavor = Flavor.prod;
    ageGroup = AgeGroup.adult;
    final log = <String>[];
    repository = _FakeRepository(log)
      ..state = ReviewPromptState(
        firstRecordedAt: DateTime(2026),
        successCount: 3,
      );
    service = _FakeService(log);
  });

  Future<ProviderContainer> container() async {
    final container = ProviderContainer(
      overrides: [
        reviewPromptRepositoryProvider.overrideWithValue(repository),
        inAppReviewServiceProvider.overrideWithValue(service),
        clockProvider.overrideWithValue(() => now),
        appBuildConfigProvider.overrideWithValue(
          AppBuildConfig(
            flavor: flavor,
            appName: 'app',
            packageName: 'app',
            version: Version(1, 2, 3),
            buildNumber: '1',
            buildSignature: '',
          ),
        ),
        authUserProvider.overrideWith(
          (ref) => User(
            id: UserId('me'),
            ageGroup: ageGroup,
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(authUserProvider, (_, _) {});
    await container.read(authUserProvider.future);
    return container;
  }

  Future<void> request() async =>
      (await container()).read(reviewUsecaseProvider).requestIfEligible();

  test('records the request before asking', () async {
    await request();

    expect(service.log, ['save', 'request']);
    expect(
      repository.state,
      ReviewPromptState(
        firstRecordedAt: DateTime(2026),
        lastRequestedAt: now,
        lastRequestedVersion: '1.2',
        requestCount: 1,
      ),
    );
  });

  test('does not ask when the record cannot be saved', () async {
    repository.failToSave = true;

    await request();

    expect(service.log, isEmpty);
  });

  test('keeps the count when the store review is unavailable', () async {
    service.available = false;
    final before = repository.state;

    await request();

    expect(repository.state, before);
    expect(service.log, isEmpty);
  });

  test('asks only once for concurrent calls', () async {
    final usecase = (await container()).read(reviewUsecaseProvider);

    await Future.wait([
      usecase.requestIfEligible(),
      usecase.requestIfEligible(),
    ]);

    expect(service.log, ['save', 'request']);
  });

  test('never asks a child', () async {
    ageGroup = AgeGroup.child;

    await request();

    expect(service.log, isEmpty);
  });

  test('never asks in the dev flavor', () async {
    flavor = Flavor.dev;

    await request();

    expect(service.log, isEmpty);
  });

  test('never asks on a desktop', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await request();

    expect(service.log, isEmpty);
  });

  test('a failing store review is not propagated', () async {
    service.fail = true;

    await request();
  });

  test('records the first launch only once', () async {
    repository.state = null;
    final usecase = (await container()).read(reviewUsecaseProvider);

    await usecase.recordLaunch();
    now = DateTime(2027);
    await usecase.recordLaunch();

    expect(
      repository.state,
      ReviewPromptState(firstRecordedAt: DateTime(2026, 6)),
    );
  });

  test('counts a success and signals the screen', () async {
    final target = await container();

    await target.read(reviewUsecaseProvider).recordSuccess();

    expect(repository.state?.successCount, 4);
    expect(target.read(reviewSignalProvider), 1);
  });

  test('a failing record is not propagated nor signalled', () async {
    repository.failToSave = true;
    final target = await container();

    await target.read(reviewUsecaseProvider).recordSuccess();

    expect(target.read(reviewSignalProvider), 0);
  });
}

class _FakeRepository implements ReviewPromptRepository {
  _FakeRepository(this.log);

  final List<String> log;
  ReviewPromptState? state;
  bool failToSave = false;

  @override
  ReviewPromptState? load() => state;

  @override
  Future<void> save(ReviewPromptState state) async {
    if (failToSave) {
      throw StateError('full');
    }
    log.add('save');
    this.state = state;
  }
}

class _FakeService implements InAppReviewService {
  _FakeService(this.log);

  final List<String> log;
  bool available = true;
  bool fail = false;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> request() async {
    if (fail) {
      throw StateError('store');
    }
    log.add('request');
  }
}
