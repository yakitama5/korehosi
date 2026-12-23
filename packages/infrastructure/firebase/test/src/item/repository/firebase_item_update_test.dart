// SDKの型を差し替えて、保存した内容を確認する
// ignore_for_file: avoid_implementing_value_types

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/common/state/firebase_storage_provider.dart';
import 'package:infrastructure_firebase/src/common/state/firestore_provider.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_item_repository.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

import '../../../test_utils/fake_firestore.dart';

void main() {
  final groupId = GroupId('group');
  late FakeFirestore database;
  late ItemRepository repository;

  setUp(() {
    database = FakeFirestore();
    final container = ProviderContainer(
      overrides: [
        firestoreProvider.overrideWithValue(database),
        firebaseStorageProvider.overrideWithValue(_Storage()),
        itemRepositoryProvider.overrideWith(FirebaseItemRepository.new),
      ],
    );
    addTearDown(container.dispose);
    repository = container.read(itemRepositoryProvider);
  });

  Map<String, dynamic> saved(String id) =>
      database.collections['groups/group/items']![id]!;

  Future<List<String>> idsByCreatedAt(SortOrder sortOrder) async {
    final page = await repository.searchItems(
      pageSize: 10,
      groupId: groupId,
      // 購入情報は読まない
      ageGroup: AgeGroup.child,
      query: ItemsSearchQuery.initial.copyWith(
        itemsOrder: ItemsOrder(
          key: ItemOrderKey.createdAt,
          sortOrder: sortOrder,
        ),
      ),
    );
    return [for (final item in page.items) item.id.value];
  }

  test('keeps the created date and the order after an edit', () async {
    database.collections['groups/group/items'] = {
      for (final (index, id) in ['a', 'b', 'c'].indexed)
        id: {
          'id': id,
          'name': id,
          'wishRank': 1,
          'purchaseStatus': 'notPurchased',
          'childViewPurchaseStatus': 'notPurchased',
          'createdAt': Timestamp(1000 + index, 123456000),
          'updatedAt': Timestamp(1000 + index, 123456000),
        },
    };
    database.serverTime = DateTime(2026, 12);

    await repository.update(
      groupId: groupId,
      itemId: ItemId('b'),
      name: 'edited',
      wishRank: 2,
    );

    expect(saved('b')['name'], 'edited');
    expect(saved('b')['createdAt'], Timestamp(1001, 123456000));
    expect(saved('b')['updatedAt'], Timestamp.fromDate(DateTime(2026, 12)));
    expect(await idsByCreatedAt(SortOrder.asc), ['a', 'b', 'c']);
    expect(await idsByCreatedAt(SortOrder.desc), ['c', 'b', 'a']);
  });

  /// すべての項目を持つ商品
  Map<String, dynamic> full() => {
    'id': 'a',
    'name': 'a',
    'wishRank': 1,
    'imagesPath': ['image'],
    'wanterName': 'Hanako',
    'wishSeason': 'season',
    'wishDate': Timestamp(5000, 0),
    'urls': ['https://example.com/a'],
    'urlThumbnails': {'https://example.com/a': 'https://example.com/a.png'},
    'memo': 'memo',
    'purchaseStatus': 'notPurchased',
    'childViewPurchaseStatus': 'notPurchased',
    'createdAt': Timestamp(1000, 0),
    'updatedAt': Timestamp(1000, 0),
  };

  Future<void> edit() => repository.update(
    groupId: groupId,
    itemId: ItemId('a'),
    name: 'edited',
    wishRank: 2,
  );

  test('keeps a reservation made while editing', () async {
    database.collections['groups/group/items'] = {'a': full()};
    database.beforeUpdate = () => saved('a').addAll({
      'purchaseStatus': 'purchasePlan',
      'childViewPurchaseStatus': 'purchasePlan',
    });

    await edit();

    expect(saved('a')['name'], 'edited');
    expect(saved('a')['purchaseStatus'], 'purchasePlan');
    expect(saved('a')['childViewPurchaseStatus'], 'purchasePlan');
  });

  test('clears the values that were removed', () async {
    database.collections['groups/group/items'] = {'a': full()};

    await edit();

    expect(saved('a'), {
      'id': 'a',
      'name': 'edited',
      'wishRank': 2,
      'imagesPath': <String>[],
      'wanterName': null,
      'wishSeason': null,
      'wishDate': null,
      'urls': null,
      'urlThumbnails': null,
      'memo': null,
      'purchaseStatus': 'notPurchased',
      'childViewPurchaseStatus': 'notPurchased',
      'createdAt': Timestamp(1000, 0),
      'updatedAt': Timestamp.fromDate(database.serverTime),
    });
  });

  test('replaces the thumbnails keyed by URL', () async {
    database.collections['groups/group/items'] = {'a': full()};

    await repository.update(
      groupId: groupId,
      itemId: ItemId('a'),
      name: 'a',
      wanterName: ' Taro ',
      wishRank: 1,
      wishDate: DateTime(2026, 3),
      urls: ['https://example.com/b'],
      urlThumbnails: {'https://example.com/b': null},
    );

    expect(saved('a')['urlThumbnails'], {'https://example.com/b': null});
    expect(saved('a')['urls'], ['https://example.com/b']);
    expect(saved('a')['wanterName'], 'Taro');
    expect(saved('a')['wishDate'], Timestamp.fromDate(DateTime(2026, 3)));
  });

  test('writes the fields an old item does not have', () async {
    database.collections['groups/group/items'] = {
      'a': {
        'id': 'a',
        'name': 'a',
        'wishRank': 1,
        'childViewPurchaseStatus': 'notPurchased',
        'createdAt': Timestamp(1000, 0),
        'updatedAt': Timestamp(1000, 0),
      },
    };

    await repository.update(
      groupId: groupId,
      itemId: ItemId('a'),
      name: 'a',
      wishRank: 1,
      memo: 'memo',
    );

    expect(saved('a')['memo'], 'memo');
    expect(saved('a'), isNot(contains('purchaseStatus')));
  });

  final notFound = throwsA(
    isA<BusinessException>().having(
      (e) => e.exceptionType,
      'type',
      BusinessExceptionType.updateTargetNotFound,
    ),
  );

  test('does not restore an item deleted while editing', () async {
    database.collections['groups/group/items'] = {'a': full()};
    database.beforeUpdate = () =>
        database.collections['groups/group/items']!.remove('a');

    await expectLater(edit(), notFound);

    expect(database.collections['groups/group/items'], isEmpty);
  });

  test('does not add an item that was deleted', () async {
    await expectLater(edit(), notFound);

    expect(database.collections['groups/group/items'], isNull);
  });

  test('sets both dates when an item is added', () async {
    database.serverTime = DateTime(2026, 12);

    final item = await repository.add(
      groupId: groupId,
      name: 'new',
      wishRank: 1,
    );

    expect(item.createdAt, DateTime(2026, 12));
    expect(item.updatedAt, DateTime(2026, 12));
  });
}

class _Storage extends Fake implements FirebaseStorage {}
