// SDKの型を差し替えて、Storageに画像が無い場合を再現する
// ignore_for_file: subtype_of_sealed_class, avoid_implementing_value_types
// ignore_for_file: must_be_immutable

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/common/state/firebase_storage_provider.dart';
import 'package:infrastructure_firebase/src/item/model/firestore_item_model.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_item_repository.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_item_provider.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  late _Document document;
  late _Storage storage;
  late ItemRepository repository;

  setUp(() {
    document = _Document(['first', 'missing', 'last']);
    storage = _Storage({'missing': 'object-not-found'});
    final container = ProviderContainer(
      overrides: [
        itemRepositoryProvider.overrideWith(FirebaseItemRepository.new),
        itemCollectionRefProvider.overrideWith(
          (ref, arg) => _Collection(document),
        ),
        itemDocumentRefProvider.overrideWith((ref, arg) => document),
        firebaseStorageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(container.dispose);
    repository = container.read(itemRepositoryProvider);
  });

  Future<PageInfo<Item>> search() => repository.searchItems(
    pageSize: 10,
    groupId: GroupId('group'),
    ageGroup: AgeGroup.child,
    query: ItemsSearchQuery.initial.copyWith(
      itemsOrder: const ItemsOrder(
        key: ItemOrderKey.wishDate,
        sortOrder: SortOrder.asc,
      ),
    ),
  );

  Future<Item?> fetch() => repository.fetchByGroupIdAndItemId(
    groupId: GroupId('group'),
    itemId: ItemId('item'),
    ageGroup: AgeGroup.child,
  );

  Future<List<String>?> update(List<String> kept) async {
    await repository.update(
      groupId: GroupId('group'),
      itemId: ItemId('item'),
      images: [
        for (final path in kept) ItemImage(id: ImageId(path), url: path),
      ],
      name: 'item',
      wishRank: 1,
    );
    return document.saved!.imagesPath;
  }

  List<String> ids(Item item) => [for (final e in item.images!) e.id.value];

  test('shows the list and the detail without the missing image', () async {
    expect(ids((await search()).items.single), ['first', 'last']);
    expect(ids((await fetch())!), ['first', 'last']);
  });

  test('fails as before for other errors', () async {
    storage.errors['missing'] = 'unauthorized';
    final unauthorized = throwsA(
      isA<FirebaseException>().having((e) => e.code, 'code', 'unauthorized'),
    );

    await expectLater(search(), unauthorized);
    await expectLater(fetch(), unauthorized);
  });

  test('does not drop the missing image when the item is edited', () async {
    expect(await update(['first', 'last']), ['first', 'last', 'missing']);
  });

  test('drops the images the user removed', () async {
    expect(await update(['first']), ['first', 'missing']);
  });

  test('saves the edit even if a removed image cannot be checked', () async {
    storage.errors['last'] = 'retry-limit-exceeded';

    expect(await update(['first']), ['first', 'missing']);
  });
}

class _Storage extends Fake implements FirebaseStorage {
  _Storage(this.errors);

  /// パスごとに返すエラーコード
  final Map<String, String> errors;

  @override
  Reference ref([String? path]) => _Reference(path!, errors[path]);
}

class _Reference extends Fake implements Reference {
  _Reference(this.path, this.error);

  final String path;
  final String? error;

  @override
  Future<String> getDownloadURL() async {
    if (error case final code?) {
      throw FirebaseException(plugin: 'firebase_storage', code: code);
    }
    return 'https://example.com/$path';
  }
}

class _Document extends Fake implements DocumentReference<FirestoreItemModel> {
  _Document(List<String> imagesPath)
    : model = FirestoreItemModel(
        id: 'item',
        name: 'item',
        wishRank: 1,
        imagesPath: imagesPath,
        purchaseStatus: PurchaseStatus.notPurchased,
        childViewPurchaseStatus: PurchaseStatus.notPurchased,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  final FirestoreItemModel model;
  FirestoreItemModel? saved;

  @override
  Future<DocumentSnapshot<FirestoreItemModel>> get([
    GetOptions? options,
  ]) async => _Snapshot(model);

  @override
  Future<void> set(FirestoreItemModel data, [SetOptions? options]) async =>
      saved = data;
}

class _Snapshot extends Fake
    implements QueryDocumentSnapshot<FirestoreItemModel> {
  _Snapshot(this.model);

  final FirestoreItemModel model;

  @override
  String get id => model.id;

  @override
  bool get exists => true;

  @override
  FirestoreItemModel data() => model;
}

class _Collection extends Fake
    implements CollectionReference<FirestoreItemModel> {
  _Collection(this.document);

  final _Document document;

  Future<QuerySnapshot<FirestoreItemModel>> _get() async =>
      _Query(_Snapshot(document.model));

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      switch (invocation.memberName) {
        #where => this,
        #get => _get(),
        _ => super.noSuchMethod(invocation),
      };
}

class _Query extends Fake implements QuerySnapshot<FirestoreItemModel> {
  _Query(this.doc);

  final QueryDocumentSnapshot<FirestoreItemModel> doc;

  @override
  List<QueryDocumentSnapshot<FirestoreItemModel>> get docs => [doc];
}
