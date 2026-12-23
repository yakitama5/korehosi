import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:infrastructure_firebase/src/common/state/firestore_provider.dart';
import 'package:infrastructure_firebase/src/item/model/firestore_purchase_model.dart';
import 'package:infrastructure_firebase/src/item/repository/purchase_reservation.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_buyer_names_provider.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_item_provider.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_purchase_provider.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

/// Firebaseを利用したリポジトリの実装
class FirebasePurchaseRepository implements PurchaseRepository {
  const FirebasePurchaseRepository(this.ref);

  final Ref ref;

  @override
  Future<Purchase?> fetchByItemId({
    required GroupId groupId,
    required ItemId itemId,
  }) {
    // `Purchase`は`Item`と同ID形態を利用する
    final purchaseId = PurchaseId(itemId.value);

    return ref
        .read(
          purchaseDocumentRefProvider(groupId: groupId, purchaseId: purchaseId),
        )
        .get()
        .then((snap) => snap.data()?.toDomainModel());
  }

  @override
  Future<Map<ItemId, Purchase>> fetchByItemIds({
    required GroupId groupId,
    required List<ItemId> itemIds,
  }) async {
    final collection = ref.read(
      purchaseCollectionRefProvider(groupId: groupId),
    );
    final snapshots = await Future.wait([
      for (final chunk in chunkForWhereIn(itemIds))
        // 通信できない場合に、購入情報がないと扱わないようにサーバーから読む
        collection
            .where(FieldPath.documentId, whereIn: chunk)
            .get(const GetOptions(source: Source.server)),
    ]);

    // `Purchase`は`Item`と同ID形態を利用する
    return {
      for (final snapshot in snapshots)
        for (final doc in snapshot.docs)
          ItemId(doc.id): doc.data().toDomainModel(),
    };
  }

  @override
  Future<void> add({
    required GroupId groupId,
    required ItemId itemId,
    int? price,
    String? buyerName,
    DateTime? planDate,
    required bool surprise,
    DateTime? sentAt,
    String? memo,
    required UserId userId,
  }) async {
    // `Purchase`は`Item`と同ID形態を利用する
    final purchaseId = PurchaseId(itemId.value);
    final itemDocRef = ref.read(
      itemDocumentRefProvider(groupId: groupId, itemId: itemId),
    );
    final purchaseDocRef = ref.read(
      purchaseDocumentRefProvider(groupId: groupId, purchaseId: purchaseId),
    );

    // Firestore用のモデルに変換
    final purchase = FirestorePurchaseModel(
      id: purchaseDocRef.id,
      memo: memo,
      surprise: surprise,
      uid: userId.value,
      buyerName: buyerName,
      planDate: planDate,
      price: price,
      sentAt: sentAt,
    );

    await runReservation(
      // 予約済の内容を上書きしないように、存在確認と登録を同時に行う
      transaction: () =>
          ref.read(firestoreProvider).runTransaction((transaction) async {
            final itemSnap = await transaction.get(itemDocRef);
            final purchaseSnap = await transaction.get(purchaseDocRef);
            ensureReservable(
              itemExists: itemSnap.exists,
              purchaseExists: purchaseSnap.exists,
            );
            _setPurchase(transaction, itemDocRef, purchaseDocRef, purchase);
          }),
      isReserved: () => purchaseDocRef
          .get(const GetOptions(source: Source.server))
          .then((snap) => snap.exists),
    );
  }

  @override
  Future<void> update({
    required GroupId groupId,
    required ItemId itemId,
    int? price,
    String? buyerName,
    DateTime? planDate,
    required bool surprise,
    DateTime? sentAt,
    String? memo,
    required UserId userId,
  }) {
    // `Purchase`は`Item`と同ID形態を利用する
    final purchaseId = PurchaseId(itemId.value);
    final itemDocRef = ref.read(
      itemDocumentRefProvider(groupId: groupId, itemId: itemId),
    );
    final purchaseDocRef = ref.read(
      purchaseDocumentRefProvider(groupId: groupId, purchaseId: purchaseId),
    );

    return ref.read(firestoreProvider).runTransaction((transaction) async {
      final itemSnap = await transaction.get(itemDocRef);
      final current = (await transaction.get(purchaseDocRef)).data();
      ensureEditable(
        itemExists: itemSnap.exists,
        reservedUid: current?.uid,
        userId: userId.value,
      );

      // Firestore用のモデルに変換 (予約者と登録日時は引き継ぐ)
      final purchase = FirestorePurchaseModel(
        id: purchaseId.value,
        memo: memo,
        surprise: surprise,
        uid: current!.uid,
        buyerName: buyerName,
        planDate: planDate,
        price: price,
        sentAt: sentAt,
        createdAt: current.createdAt,
      );
      _setPurchase(transaction, itemDocRef, purchaseDocRef, purchase);
    });
  }

  /// 購入情報の登録と、欲しいものの購入状況の更新を行う
  void _setPurchase(
    Transaction transaction,
    DocumentReference<Object?> itemDocRef,
    DocumentReference<FirestorePurchaseModel> purchaseDocRef,
    FirestorePurchaseModel purchase,
  ) {
    // 子どもも読めるため、大人の状況は書かない (大人は購入情報から判定する)。
    // `purchaseStatus`は旧アプリが必須とするため、同じ値で残す
    final status = purchase.purchaseStatus(ageGroup: AgeGroup.child).name;
    transaction
        // 購入状況の登録
        .set(purchaseDocRef, purchase)
        // 欲しいものドキュメントの購入状況を同時に更新する
        .update(itemDocRef, {
          'purchaseStatus': status,
          'childViewPurchaseStatus': status,
        });
  }

  @override
  Future<void> delete({
    required GroupId groupId,
    required ItemId itemId,
  }) async {
    final firestore = ref.read(firestoreProvider);
    await firestore.runTransaction((transaction) async {
      final itemDocRef = ref.watch(
        itemDocumentRefProvider(groupId: groupId, itemId: itemId),
      );
      // Itemコレクションと同一IDを利用
      final purchaseId = PurchaseId(itemId.value);
      final purchaseDocRef = ref.read(
        purchaseDocumentRefProvider(groupId: groupId, purchaseId: purchaseId),
      );

      transaction
          // ドキュメントの削除
          .delete(purchaseDocRef)
          // 購入状況の更新
          .update(itemDocRef, {
            'purchaseStatus': PurchaseStatus.notPurchased.name,
            'childViewPurchaseStatus': PurchaseStatus.notPurchased.name,
          });
    });
  }

  @override
  Future<List<String>> fetchBuyerNameHistories({required GroupId groupId}) =>
      ref
          .watch(buyerNameCollectionRefProvider(groupId: groupId))
          .get()
          .then((snap) => snap.docs.map((doc) => doc.data().name).toList());
}

/// `whereIn` に指定できる件数ごとに分割する
List<List<T>> chunkForWhereIn<T>(List<T> values) {
  const limit = 30;

  return [
    for (var start = 0; start < values.length; start += limit)
      values.sublist(start, min(start + limit, values.length)),
  ];
}
