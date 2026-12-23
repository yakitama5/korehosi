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

import '../../test_utils/recording_analytics_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const limit = 30;
  late _FakeItemRepository items;

  setUp(() => items = _FakeItemRepository());

  Future<ItemUsecase> usecase(Group currentGroup) async {
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        analyticsServiceProvider.overrideWithValue(RecordingAnalyticsService()),
        itemRepositoryProvider.overrideWithValue(items),
        messagingServiceProvider.overrideWithValue(_FakeMessagingService()),
        storageServiceProvider.overrideWithValue(_FakeStorageService()),
        currentGroupProvider.overrideWith((ref) => currentGroup),
        authUserProvider.overrideWith((ref) => _user),
      ],
    );
    addTearDown(container.dispose);
    container.listen(authUserProvider, (_, _) {});
    await container.read(authUserProvider.future);
    return container.read(itemUsecaseProvider);
  }

  Future<void> add(ItemUsecase usecase) => usecase.add(
    name: 'item',
    wishRank: 1,
    generateItemDetailRoute: (id) => '/items/item/${id.value}',
  );

  final throwsLimitOver = throwsA(
    isA<BusinessException>().having(
      (e) => e.exceptionType,
      'exceptionType',
      BusinessExceptionType.registrationItemPolicyLimitOver,
    ),
  );

  test('the limit is $limit', () => expect(itemConfig.limitItemCount, limit));

  for (final (itemCount, premium, allowed) in <(int?, bool, bool)>[
    // 登録数が反映される前のグループ
    (null, false, true),
    (0, false, true),
    (limit - 1, false, true),
    (limit, false, false),
    // 上限が効く前に超えていたグループ
    (limit + 1, false, false),
    (limit - 1, true, true),
    (limit, true, true),
    (limit + 1, true, true),
  ]) {
    final name = 'itemCount: $itemCount, premium: $premium';
    final group = _group('target', itemCount: itemCount, premium: premium);

    test('add is ${allowed ? 'allowed' : 'rejected'} ($name)', () async {
      final target = await usecase(group);

      await (allowed ? add(target) : expectLater(add(target), throwsLimitOver));

      expect(items.calls, [if (allowed) 'add target']);
    });

    test(
      'copy and move are ${allowed ? 'allowed' : 'rejected'} ($name)',
      () async {
        final source = await usecase(_group('source'));

        Future<void> copy() => source.copyToGroup(
          item: _item,
          targetGroup: group,
        );
        Future<void> move() => source.moveToGroup(
          item: _item,
          targetGroup: group,
        );
        if (allowed) {
          await copy();
          await move();
        } else {
          await expectLater(copy(), throwsLimitOver);
          await expectLater(move(), throwsLimitOver);
        }

        // 移動先に登録できない時は、移動元を残す
        expect(items.calls, [
          if (allowed) ...['add target', 'add target', 'delete source'],
        ]);
      },
    );
  }

  test('a free group over the limit can still be edited and emptied', () async {
    final over = await usecase(_group('over', itemCount: limit + 5));

    await over.update(itemId: _item.id, name: 'renamed', wishRank: 1);
    await over.moveToGroup(item: _item, targetGroup: _group('target'));
    await over.delete(itemId: _item.id);

    expect(items.calls, [
      'update over',
      'add target',
      'delete over',
      'delete over',
    ]);
  });
}

final _user = User(
  id: UserId('user'),
  name: 'user',
  ageGroup: AgeGroup.adult,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final _item = Item(
  id: ItemId('item'),
  name: 'item',
  wishRank: 1,
  purchaseStatus: PurchaseStatus.notPurchased,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Group _group(String id, {int? itemCount = 0, bool premium = false}) => Group(
  id: GroupId(id),
  name: id,
  joinUids: const [],
  ownerUid: UserId('owner'),
  itemCount: itemCount,
  premium: premium,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _FakeItemRepository implements ItemRepository {
  final calls = <String>[];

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
    calls.add('add ${groupId.value}');
    return _item;
  }

  @override
  Future<void> delete({
    required GroupId groupId,
    required ItemId itemId,
  }) async => calls.add('delete ${groupId.value}');

  @override
  Future<void> update({
    required GroupId groupId,
    required ItemId itemId,
    List<ItemImage>? images,
    List<XFile>? uploadImages,
    required String name,
    String? wanterName,
    required double wishRank,
    String? wishSeason,
    DateTime? wishDate,
    List<String>? urls,
    Map<String, String?>? urlThumbnails,
    String? memo,
  }) async => calls.add('update ${groupId.value}');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMessagingService implements MessagingService {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #sendMessage
      ? Future<void>.value()
      : super.noSuchMethod(invocation);
}

class _FakeStorageService implements StorageService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
