// SDKの型を差し替えて、通信できない場合の取得を再現する
// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/item/model/firestore_item_model.dart';
import 'package:infrastructure_firebase/src/item/model/firestore_purchase_model.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_item_repository.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_purchase_repository.dart';
import 'package:infrastructure_firebase/src/item/repository/firestore_items_cursor.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_item_provider.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_purchase_provider.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

/// 通信できない場合に、キャッシュの欠けた結果を使わないことの確認
void main() {
  ProviderContainer containerWith({
    required bool itemsOnline,
    required bool purchasesOnline,
  }) {
    final container = ProviderContainer(
      overrides: [
        itemRepositoryProvider.overrideWith(FirebaseItemRepository.new),
        purchaseRepositoryProvider.overrideWith(FirebasePurchaseRepository.new),
        itemCollectionRefProvider.overrideWith(
          (ref, arg) => _FakeCollection<FirestoreItemModel>(
            online: itemsOnline,
            docs: [_Doc('item', _model)],
          ),
        ),
        purchaseCollectionRefProvider.overrideWith(
          (ref, arg) => _FakeCollection<FirestorePurchaseModel>(
            online: purchasesOnline,
            docs: const [],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<PageInfo<Item>> search(
    ProviderContainer container, {
    required ItemOrderKey key,
    ItemsCursor? cursor,
    List<PurchaseStatus>? statuses,
  }) => container
      .read(itemRepositoryProvider)
      .searchItems(
        cursor: cursor,
        pageSize: 10,
        groupId: GroupId('group'),
        ageGroup: AgeGroup.adult,
        query: ItemsSearchQuery.initial.copyWith(
          purchaseStatuses:
              statuses ?? ItemsSearchQuery.initial.purchaseStatuses,
          itemsOrder: ItemsOrder(key: key, sortOrder: SortOrder.asc),
        ),
      );

  final unavailable = throwsA(
    isA<FirebaseException>().having((e) => e.code, 'code', 'unavailable'),
  );
  // 2ページ目以降は件数を取得しないため、取得そのもので失敗する必要がある
  final next = FirestoreQueryCursor(
    last: _Doc('previous', _model),
    totalCount: 20,
  );

  test('fails instead of showing a reserved item as not purchased', () async {
    final container = containerWith(itemsOnline: true, purchasesOnline: false);

    await expectLater(
      search(container, key: ItemOrderKey.name, cursor: next),
      unavailable,
    );
  });

  test('fails instead of ending the list at the cached items', () async {
    final container = containerWith(itemsOnline: false, purchasesOnline: true);

    await expectLater(
      search(container, key: ItemOrderKey.name, cursor: next),
      unavailable,
    );
    await expectLater(
      search(container, key: ItemOrderKey.wishDate),
      unavailable,
    );
    await expectLater(
      search(
        container,
        key: ItemOrderKey.name,
        statuses: [PurchaseStatus.purchasePlan],
      ),
      unavailable,
    );
  });

  test('fails when the purchases to filter by are unavailable', () async {
    final container = containerWith(itemsOnline: true, purchasesOnline: false);

    for (final status in [
      PurchaseStatus.notPurchased,
      PurchaseStatus.purchasePlan,
    ]) {
      await expectLater(
        search(container, key: ItemOrderKey.name, statuses: [status]),
        unavailable,
      );
    }
  });
}

const _model = FirestoreItemModel(
  id: 'item',
  name: 'item',
  wishRank: 1,
  childViewPurchaseStatus: PurchaseStatus.notPurchased,
);

/// 通信できない場合、サーバー指定の取得は失敗し、指定がなければ
/// キャッシュにある分 (ここでは0件) を返す
class _FakeCollection<T> extends Fake implements CollectionReference<T> {
  _FakeCollection({required this.online, required this.docs});

  final bool online;
  final List<QueryDocumentSnapshot<T>> docs;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      switch (invocation.memberName) {
        #where || #orderBy || #limit || #startAfterDocument => this,
        #get => _get(invocation.positionalArguments.firstOrNull as GetOptions?),
        _ => super.noSuchMethod(invocation),
      };

  Future<QuerySnapshot<T>> _get(GetOptions? options) async {
    if (!online && options?.source == Source.server) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
    }

    return _Snapshot(online ? docs : []);
  }
}

class _Snapshot<T> extends Fake implements QuerySnapshot<T> {
  _Snapshot(this.docs);

  @override
  final List<QueryDocumentSnapshot<T>> docs;
}

class _Doc<T> extends Fake implements QueryDocumentSnapshot<T> {
  _Doc(this.id, this._data);

  @override
  final String id;
  final T _data;

  @override
  T data() => _data;
}
