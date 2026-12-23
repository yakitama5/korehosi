// SDKの型を差し替えて、読み書きする値を確認する
// ignore_for_file: subtype_of_sealed_class, avoid_implementing_value_types

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/common/state/firebase_storage_provider.dart';
import 'package:infrastructure_firebase/src/common/state/firestore_provider.dart';
import 'package:infrastructure_firebase/src/item/model/firestore_item_model.dart';
import 'package:infrastructure_firebase/src/item/model/firestore_purchase_model.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_item_repository.dart';
import 'package:infrastructure_firebase/src/item/repository/firebase_purchase_repository.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_item_provider.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_purchase_provider.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

/// 子どもに予約を知らせないための値と、他の人の予約を守ることの確認
void main() {
  const plan = PurchaseStatus.purchasePlan;
  const done = PurchaseStatus.purchased;
  const hidden = PurchaseStatus.notPurchased;
  final sentAt = DateTime(2026, 2);
  // surprise, sentAt, 大人の状況, 子どもの状況
  final cases = [
    (true, null, plan, hidden),
    (false, null, plan, plan),
    (true, sentAt, done, done),
    (false, sentAt, done, done),
  ];

  late _Database database;
  late ProviderContainer container;

  setUp(() {
    database = _Database();
    container = ProviderContainer(
      overrides: [
        firestoreProvider.overrideWithValue(database),
        firebaseStorageProvider.overrideWithValue(_Storage()),
        itemRepositoryProvider.overrideWith(FirebaseItemRepository.new),
        purchaseRepositoryProvider.overrideWith(FirebasePurchaseRepository.new),
        itemCollectionRefProvider.overrideWith(
          (ref, arg) => _Collection<FirestoreItemModel>('items', database),
        ),
        purchaseCollectionRefProvider.overrideWith(
          (ref, arg) =>
              _Collection<FirestorePurchaseModel>('purchases', database),
        ),
      ],
    );
    addTearDown(container.dispose);
  });

  FirestorePurchaseModel purchase({
    required bool surprise,
    required DateTime? sentAt,
    String uid = 'me',
  }) => FirestorePurchaseModel(
    id: 'item',
    surprise: surprise,
    sentAt: sentAt,
    uid: uid,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  for (final (surprise, sentAt, adult, child) in cases) {
    final name = 'surprise: $surprise sent: ${sentAt != null}';

    for (final (ageGroup, status) in [
      (AgeGroup.adult, adult),
      (AgeGroup.child, child),
    ]) {
      test('reads the status for ${ageGroup.name}: $name', () async {
        database.documents = {
          'items': FirestoreItemModel(
            id: 'item',
            name: 'item',
            wishRank: 1,
            purchaseStatus: adult,
            childViewPurchaseStatus: child,
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
          'purchases': purchase(surprise: surprise, sentAt: sentAt),
        };
        final repository = container.read(itemRepositoryProvider);

        final page = await repository.searchItems(
          pageSize: 10,
          groupId: GroupId('group'),
          ageGroup: ageGroup,
          // 件数の取得がない並び順
          query: ItemsSearchQuery.initial.copyWith(
            itemsOrder: const ItemsOrder(
              key: ItemOrderKey.wishDate,
              sortOrder: SortOrder.asc,
            ),
          ),
        );
        final detail = await repository.fetchByGroupIdAndItemId(
          groupId: GroupId('group'),
          itemId: ItemId('item'),
          ageGroup: ageGroup,
        );

        for (final item in [page.items.single, detail!]) {
          expect(item.purchaseStatus, status);
          expect(item.purchase == null, ageGroup == AgeGroup.child);
        }
      });
    }

    for (final isUpdate in [false, true]) {
      final action = isUpdate ? 'update' : 'add';

      test('writes both statuses by $action: $name', () async {
        database.documents = {
          'items': null,
          if (isUpdate) 'purchases': purchase(surprise: true, sentAt: null),
        };
        final repository = container.read(purchaseRepositoryProvider);

        await (isUpdate ? repository.update : repository.add)(
          groupId: GroupId('group'),
          itemId: ItemId('item'),
          surprise: surprise,
          sentAt: sentAt,
          userId: UserId('me'),
        );

        final written = database.written['purchases']!;
        expect((written as FirestorePurchaseModel).uid, 'me');
        expect(written.surprise, surprise);
        expect(database.written['items'], {
          'purchaseStatus': adult.name,
          'childViewPurchaseStatus': child.name,
        });
      });
    }
  }

  for (final isUpdate in [false, true]) {
    final action = isUpdate ? 'update' : 'add';

    test('does not overwrite another reservation by $action', () async {
      database.documents = {
        'items': null,
        'purchases': purchase(surprise: true, sentAt: null, uid: 'other'),
      };
      final repository = container.read(purchaseRepositoryProvider);

      await expectLater(
        (isUpdate ? repository.update : repository.add)(
          groupId: GroupId('group'),
          itemId: ItemId('item'),
          surprise: false,
          userId: UserId('me'),
        ),
        throwsA(
          isA<BusinessException>().having(
            (e) => e.exceptionType,
            'type',
            BusinessExceptionType.purchaseAlreadyReserved,
          ),
        ),
      );
      expect(database.written, isEmpty);
    });
  }
}

/// コレクションごとに1件のドキュメントを持つ
class _Database extends Fake implements FirebaseFirestore {
  /// キーがあれば存在する。値は読み取る内容
  Map<String, Object?> documents = {};

  /// トランザクションで書き込んだ内容
  final written = <String, Object?>{};

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) => transactionHandler(_Transaction(this));
}

class _Transaction extends Fake implements Transaction {
  _Transaction(this.database);

  final _Database database;

  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> documentReference,
  ) => documentReference.get();

  @override
  Transaction set<T>(
    DocumentReference<T> documentReference,
    T data, [
    SetOptions? options,
  ]) {
    database.written[(documentReference as _Document<T>).name] = data;
    return this;
  }

  @override
  Transaction update(
    DocumentReference<Object?> documentReference,
    Map<Object, Object?> data,
  ) {
    database.written[(documentReference as _Document).name] = data;
    return this;
  }
}

class _Collection<T> extends Fake implements CollectionReference<T> {
  _Collection(this.name, this.database);

  final String name;
  final _Database database;

  @override
  DocumentReference<T> doc([String? path]) => _Document<T>(name, database);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      switch (invocation.memberName) {
        #where => this,
        #get => Future<QuerySnapshot<T>>.syncValue(
          _Query<T>([
            if (database.documents.containsKey(name))
              _Snapshot<T>(database.documents[name] as T?),
          ]),
        ),
        _ => super.noSuchMethod(invocation),
      };
}

class _Document<T> extends Fake implements DocumentReference<T> {
  _Document(this.name, this.database);

  final String name;
  final _Database database;

  @override
  String get id => 'item';

  @override
  Future<DocumentSnapshot<T>> get([GetOptions? options]) async => _Snapshot<T>(
    database.documents[name] as T?,
    exists: database.documents.containsKey(name),
  );
}

class _Query<T> extends Fake implements QuerySnapshot<T> {
  _Query(this.docs);

  @override
  final List<QueryDocumentSnapshot<T>> docs;
}

class _Snapshot<T> extends Fake implements QueryDocumentSnapshot<T> {
  _Snapshot(this._data, {this.exists = true});

  final T? _data;

  @override
  final bool exists;

  @override
  String get id => 'item';

  @override
  T data() => _data as T;
}

class _Storage extends Fake implements FirebaseStorage {}
