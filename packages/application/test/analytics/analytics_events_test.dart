import 'dart:async';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/group.dart' hide group;
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/notification.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

import '../test_utils/recording_analytics_service.dart';

/// 送信値に含まれてはいけない入力
const _secrets = [
  'SECRET-NAME',
  'SECRET-WANTER',
  'SECRET-MEMO',
  'SECRET-URL',
  'SECRET-BUYER',
  'SECRET-ID',
  '98765',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RecordingAnalyticsService analytics;
  late _FakeItemRepository items;
  late _FakePurchaseRepository purchases;
  late _FakeGroupRepository groups;
  late _FakeMessagingService messaging;
  late Group? currentGroup;

  setUp(() {
    analytics = RecordingAnalyticsService();
    items = _FakeItemRepository();
    purchases = _FakePurchaseRepository();
    groups = _FakeGroupRepository();
    messaging = _FakeMessagingService();
    currentGroup = _group();
  });

  tearDown(() {
    final sent = analytics.log.join('\n');
    for (final secret in _secrets) {
      expect(sent, isNot(contains(secret)));
    }
  });

  ProviderContainer container() {
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        analyticsServiceProvider.overrideWithValue(analytics),
        itemRepositoryProvider.overrideWithValue(items),
        purchaseRepositoryProvider.overrideWithValue(purchases),
        groupRepositoryProvider.overrideWithValue(groups),
        messagingServiceProvider.overrideWithValue(messaging),
        currentGroupProvider.overrideWith((ref) => currentGroup),
        authUserProvider.overrideWith((ref) => _user),
      ],
    );
    addTearDown(container.dispose);
    container.listen(authUserProvider, (_, _) {});
    return container;
  }

  Future<void> addItem(ProviderContainer container) async {
    await container.read(authUserProvider.future);
    await container
        .read(itemUsecaseProvider)
        .add(
          name: 'SECRET-NAME',
          wanterName: 'SECRET-WANTER',
          wishRank: 1,
          memo: 'SECRET-MEMO',
          urls: ['https://SECRET-URL.example'],
          generateItemDetailRoute: (id) => '/items/item/${id.value}',
        );
  }

  Future<void> reserve(ProviderContainer container) => container
      .read(purchaseUsecaseProvider)
      .add(
        itemId: ItemId('SECRET-ID'),
        price: 98765,
        buyerName: 'SECRET-BUYER',
        memo: 'SECRET-MEMO',
        surprise: true,
        entry: PurchaseEntry.list,
      );

  const success =
      'item_create_completed {input_source: manual, result: success}';

  test('a created item is counted once', () async {
    await addItem(container());

    expect(analytics.log, [success]);
  });

  test('a failed notification does not change the result', () async {
    messaging.error = Exception('offline');

    await expectLater(addItem(container()), throwsException);

    expect(analytics.log, [success]);
  });

  test('a failed creation is counted per attempt', () async {
    items.error = Exception('SECRET-ID');
    final target = container();

    await expectLater(addItem(target), throwsException);
    await expectLater(addItem(target), throwsException);

    expect(
      analytics.log,
      List.filled(
        2,
        'item_create_completed {input_source: manual, result: failed}',
      ),
    );
  });

  test('the registration limit is reported as limit', () async {
    currentGroup = _group(itemCount: itemConfig.limitItemCount);

    await expectLater(
      addItem(container()),
      throwsA(isA<BusinessException>()),
    );

    expect(analytics.log, [
      'item_create_completed {input_source: manual, result: limit}',
    ]);
  });

  for (final (name, error, result) in <(String, Exception?, String)>[
    ('succeeded', null, 'success'),
    (
      'lost the race',
      const BusinessException(BusinessExceptionType.purchaseAlreadyReserved),
      'conflict',
    ),
    ('failed', Exception('SECRET-ID'), 'failed'),
  ]) {
    test('a reservation that $name is counted once', () async {
      purchases.error = error;

      final reservation = reserve(container());
      if (error == null) {
        await reservation;
      } else {
        await expectLater(reservation, throwsException);
      }

      expect(analytics.log, [
        'purchase_reserve_result {entry: list, result: $result}',
      ]);
    });
  }

  for (final (code, result) in <(JoinGroupErrorCode?, String)>[
    (null, 'success'),
    (JoinGroupErrorCode.joinedGroup, 'already_joined'),
    (JoinGroupErrorCode.invalidDate, 'expired'),
    (JoinGroupErrorCode.overCount, 'over_limit'),
    (JoinGroupErrorCode.invalidRequest, 'invalid'),
    (JoinGroupErrorCode.notAuth, 'not_auth'),
  ]) {
    test('joining with $code is reported as $result', () async {
      groups.code = code;

      final join = container()
          .read(groupUsecaseProvider)
          .joinGroup(shareLinkId: ShareLinkId('SECRET-ID'));
      if (code == null) {
        await join;
      } else {
        await expectLater(join, throwsA(isA<BusinessException>()));
      }

      expect(analytics.log, ['invite_join_result {result: $result}']);
    });
  }

  test('each join request is counted, including failures', () async {
    groups.error = Exception('SECRET-ID');
    final usecase = container().read(groupUsecaseProvider);

    for (var i = 0; i < 2; i++) {
      await expectLater(
        usecase.joinGroup(shareLinkId: ShareLinkId('SECRET-ID')),
        throwsException,
      );
    }

    expect(
      analytics.log,
      List.filled(2, 'invite_join_result {result: failed}'),
    );
  });

  test('only changes of the wanter filter are counted', () {
    final target = container()..listen(itemsSearchQueryProvider, (_, _) {});
    target.read(itemsSearchQueryProvider.notifier)
      ..resetWanter()
      ..clearFilters()
      ..changeWanterName('SECRET-WANTER')
      ..changeWanterName('SECRET-WANTER')
      ..selectUnsetWanter()
      ..resetWanter()
      ..selectUnsetWanter()
      ..clearFilters()
      ..changeMinimumWishRank(2)
      ..clearFilters();

    const apply = 'wanter_filter_applied {action: apply}';
    const clear = 'wanter_filter_applied {action: clear}';
    expect(analytics.log, [apply, apply, clear, apply, clear]);
  });

  for (final (name, failure) in <(String, Future<void> Function())>[
    ('synchronously', () => throw StateError('analytics')),
    ('asynchronously', () => Future.error(StateError('analytics'))),
  ]) {
    test('analytics failing $name does not fail the operations', () async {
      analytics = RecordingAnalyticsService(failure: failure);
      final target = container();

      await addItem(target);
      await reserve(target);
      await target
          .read(groupUsecaseProvider)
          .joinGroup(shareLinkId: ShareLinkId('SECRET-ID'));

      expect(analytics.events, hasLength(3));
    });
  }

  test('the operations leave no input in the log', () async {
    final lines = <String>[];

    await runZoned(
      () async {
        final target = container();
        await addItem(target);
        await reserve(target);
        purchases.error = const BusinessException(
          BusinessExceptionType.purchaseAlreadyReserved,
        );
        await expectLater(reserve(target), throwsException);
        analytics = RecordingAnalyticsService();
        groups.code = JoinGroupErrorCode.invalidDate;
        await expectLater(
          target
              .read(groupUsecaseProvider)
              .joinGroup(shareLinkId: ShareLinkId('SECRET-ID')),
          throwsException,
        );
      },
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => lines.add(line),
      ),
    );

    for (final secret in _secrets) {
      expect(lines.join('\n'), isNot(contains(secret)));
    }
  });

  test('a missing analytics service does not fail an operation', () async {
    final target = ProviderContainer(
      overrides: [groupRepositoryProvider.overrideWithValue(groups)],
    );
    addTearDown(target.dispose);

    await target
        .read(groupUsecaseProvider)
        .joinGroup(shareLinkId: ShareLinkId('invite'));
  });
}

final _user = User(
  id: UserId('SECRET-ID'),
  name: 'SECRET-BUYER',
  ageGroup: AgeGroup.adult,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Group _group({int itemCount = 0}) => Group(
  id: GroupId('SECRET-ID'),
  name: 'family',
  joinUids: const [],
  ownerUid: UserId('owner'),
  itemCount: itemCount,
  premium: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _FakeItemRepository implements ItemRepository {
  Exception? error;

  @override
  Future<Item> add({
    required GroupId groupId,
    List<XFile>? uploadImages,
    required String name,
    String? wanterName,
    required double wishRank,
    String? wishSeason,
    DateTime? wishDate,
    List<String>? urls,
    Map<String, String?>? urlThumbnails,
    String? memo,
  }) async {
    if (error case final error?) {
      throw error;
    }
    return Item(
      id: ItemId('SECRET-ID'),
      name: name,
      wishRank: wishRank,
      purchaseStatus: PurchaseStatus.notPurchased,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePurchaseRepository implements PurchaseRepository {
  Exception? error;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #add) {
      return error == null ? Future<void>.value() : Future<void>.error(error!);
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakeGroupRepository implements GroupRepository {
  JoinGroupErrorCode? code;
  Exception? error;

  @override
  Future<JoinGroupErrorCode?> joinGroup({
    required ShareLinkId shareLinkId,
  }) async {
    if (error case final error?) {
      throw error;
    }
    return code;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMessagingService implements MessagingService {
  Exception? error;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #sendMessage) {
      return error == null ? Future<void>.value() : Future<void>.error(error!);
    }
    return super.noSuchMethod(invocation);
  }
}
