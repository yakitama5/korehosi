import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cross_file/cross_file.dart';
import 'package:infrastructure_firebase/src/common/converter/json_key.dart';
import 'package:infrastructure_firebase/src/common/enum/firestore_columns.dart';
import 'package:infrastructure_firebase/src/common/state/firebase_storage_provider.dart';
import 'package:infrastructure_firebase/src/item/model/firestore_item_model.dart';
import 'package:infrastructure_firebase/src/item/repository/firestore_items_cursor.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_item_provider.dart';
import 'package:infrastructure_firebase/src/item/state/firestore_wanter_names_provider.dart';
import 'package:packages_core/util.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

/// クエリは通信できないとキャッシュにある分だけを返すため、サーバーから読む。
/// 欠けた結果を、全件や「未購入」として表示しないようにする。
const _fromServer = GetOptions(source: Source.server);

/// Firebaseを利用したリポジトリの実装
class FirebaseItemRepository implements ItemRepository {
  const FirebaseItemRepository(this.ref);

  final Ref ref;

  PurchaseRepository get _purchaseRepository =>
      ref.read(purchaseRepositoryProvider);

  @override
  Future<PageInfo<Item>> searchItems({
    ItemsCursor? cursor,
    required int pageSize,
    required GroupId groupId,
    required AgeGroup ageGroup,
    required ItemsSearchQuery query,
  }) async {
    // 明細の取得と絞り込み
    final itemsQuery = ref
        .read(itemCollectionRefProvider(groupId: groupId))
        .where(itemsSearchFilter(ageGroup: ageGroup, query: query));
    final previous = cursor as FirestoreItemsCursor?;

    // データの取得
    late final List<QueryDocumentSnapshot<FirestoreItemModel>> docs;
    late final int totalCount;
    FirestoreItemsCursor? nextCursor;
    // 絞り込みに使った購入情報。読み直すと、条件に合わない状況を表示し得る
    Map<ItemId, Purchase>? filteredPurchases;
    var orderedQuery = itemsQuery;
    for (final (:field, :descending) in itemsOrderBy(query)) {
      orderedQuery = orderedQuery.orderBy(field, descending: descending);
    }
    if (query.itemsOrder.key == ItemOrderKey.wishDate ||
        needsPurchaseToFilter(ageGroup, query.purchaseStatuses)) {
      // アプリで並べる・絞り込むため全件を読む。続きのページは読み直さない
      final (allDocs, allPurchases) = switch (previous) {
        FirestoreSortedCursor(:final rest, :final purchases) => (
          rest,
          purchases,
        ),
        _ => await _fetchAllItems(
          orderedQuery,
          groupId: groupId,
          ageGroup: ageGroup,
          query: query,
        ),
      };
      filteredPurchases = allPurchases;
      docs = allDocs.take(pageSize).toList();
      totalCount = previous?.totalCount ?? allDocs.length;
      if (allDocs.length > pageSize) {
        nextCursor = FirestoreSortedCursor(
          rest: allDocs.sublist(pageSize),
          totalCount: totalCount,
          purchases: allPurchases,
        );
      }
    } else {
      // 全件数の取得は最初のページだけにする
      totalCount =
          previous?.totalCount ?? (await itemsQuery.count().get()).count ?? 0;
      var pageQuery = orderedQuery;
      if (previous case FirestoreQueryCursor(:final last)) {
        pageQuery = pageQuery.startAfterDocument(last);
      }
      docs = (await pageQuery.limit(pageSize).get(_fromServer)).docs;
      if (docs.length == pageSize) {
        nextCursor = FirestoreQueryCursor(
          last: docs.last,
          totalCount: totalCount,
        );
      }
    }

    final purchases =
        filteredPurchases ??
        await fetchPurchasesForViewer(
          ageGroup: ageGroup,
          itemIds: [for (final doc in docs) ItemId(doc.id)],
          fetch: (itemIds) => _purchaseRepository.fetchByItemIds(
            groupId: groupId,
            itemIds: itemIds,
          ),
        );

    final items = await Future.wait(
      docs.map((e) async {
        // 購入詳細は大人だけが取得する。子どもは安全な投影値だけを使う。
        final purchase = purchases[ItemId(e.id)];

        // 画像をURL化
        final images = await fetchItemImages(e.data().imagesPath, _downloadUrl);

        return e.data().toDomainModel(
          purchase: purchase,
          images: images,
          purchaseStatus: ageGroup == AgeGroup.adult
              ? purchase.status(ageGroup)
              : e.data().childViewPurchaseStatus,
        );
      }).toList(),
    );

    return PageInfo(
      items: items,
      totalCount: totalCount,
      nextCursor: nextCursor,
    );
  }

  /// 全件を読み、クエリではできない並び替えと絞り込みをする
  ///
  /// 絞り込んだ場合は、判定に使った購入情報も返す
  Future<
    (List<QueryDocumentSnapshot<FirestoreItemModel>>, Map<ItemId, Purchase>?)
  >
  _fetchAllItems(
    Query<FirestoreItemModel> itemsQuery, {
    required GroupId groupId,
    required AgeGroup ageGroup,
    required ItemsSearchQuery query,
  }) async {
    final docs = (await itemsQuery.get(_fromServer)).docs.toList();
    if (query.itemsOrder.key == ItemOrderKey.wishDate) {
      docs.sort(
        (left, right) => compareWishDates(
          left.data().wishDate,
          right.data().wishDate,
          descending: query.itemsOrder.sortOrder == SortOrder.desc,
        ),
      );
    }
    if (needsPurchaseToFilter(ageGroup, query.purchaseStatuses)) {
      final purchases = await fetchPurchasesForViewer(
        ageGroup: ageGroup,
        itemIds: [for (final doc in docs) ItemId(doc.id)],
        fetch: (itemIds) => _purchaseRepository.fetchByItemIds(
          groupId: groupId,
          itemIds: itemIds,
        ),
      );
      docs.retainWhere(
        (doc) => query.purchaseStatuses.contains(
          purchases[ItemId(doc.id)].status(AgeGroup.adult),
        ),
      );
      return (docs, purchases);
    }
    return (docs, null);
  }

  @override
  Future<Item?> fetchByGroupIdAndItemId({
    required GroupId groupId,
    required ItemId itemId,
    required AgeGroup ageGroup,
  }) async {
    final snap = await ref
        .read(itemDocumentRefProvider(groupId: groupId, itemId: itemId))
        .get();

    if (!snap.exists) {
      return null;
    }

    // 購入詳細は大人だけが取得する。子どもは安全な投影値だけを使う。
    final item = snap.data()!;
    final purchase = ageGroup == AgeGroup.adult
        ? await _purchaseRepository.fetchByItemId(
            groupId: groupId,
            itemId: itemId,
          )
        : null;

    // 画像をURL化
    final images = await fetchItemImages(item.imagesPath, _downloadUrl);
    return item.toDomainModel(
      purchaseStatus: ageGroup == AgeGroup.adult
          ? purchase.status(ageGroup)
          : item.childViewPurchaseStatus,
      purchase: purchase,
      images: images,
    );
  }

  @override
  Future<List<Item>> findByNormalizedUrls({
    required GroupId groupId,
    required AgeGroup ageGroup,
    required Set<String> urls,
  }) async {
    // 旧バージョンが登録した分も対象にするため、全件を読んで照合する
    final snapshot = await ref
        .read(itemCollectionRefProvider(groupId: groupId))
        .get(_fromServer);

    final matched = [
      for (final doc in snapshot.docs)
        if (hasNormalizedUrl(doc.data().urls, urls)) doc,
    ];
    final purchases = await fetchPurchasesForViewer(
      ageGroup: ageGroup,
      itemIds: [for (final doc in matched) ItemId(doc.id)],
      fetch: (itemIds) => _purchaseRepository.fetchByItemIds(
        groupId: groupId,
        itemIds: itemIds,
      ),
    );

    return [
      for (final doc in matched)
        doc.data().toDomainModel(
          purchaseStatus: ageGroup == AgeGroup.adult
              ? purchases[ItemId(doc.id)].status(ageGroup)
              : doc.data().childViewPurchaseStatus,
        ),
    ];
  }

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
    // 新しいドキュメントを取得
    final docRef = ref.read(itemDocumentRefProvider(groupId: groupId));
    final itemId = ItemId(docRef.id);

    // 新規画像分をアップロード
    final imageIds = await _uploadItemImage(uploadImages, groupId, itemId);

    // Firestore用のモデルに変換
    final docModel = FirestoreItemModel(
      id: itemId.value,
      name: name,
      wishRank: wishRank,
      imagesPath: imageIds.map((e) => e.value).toList(),
      memo: memo,
      urls: urls,
      urlThumbnails: urlThumbnails,
      wanterName: normalizeWanterName(wanterName),
      wishSeason: wishSeason,
      wishDate: wishDate,
      childViewPurchaseStatus: PurchaseStatus.notPurchased,
    );

    // 登録
    await docRef.set(docModel);

    // 結果を返却
    final addedDoc = await docRef.get(
      const GetOptions(
        serverTimestampBehavior: ServerTimestampBehavior.estimate,
      ),
    );
    return addedDoc.data()!.toDomainModel(
      purchaseStatus: PurchaseStatus.notPurchased,
    );
  }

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
  }) async {
    // 更新前の内容を取得
    final docRef = ref.read(
      itemDocumentRefProvider(groupId: groupId, itemId: itemId),
    );
    final prevItem = await docRef.get();

    if (!prevItem.exists) {
      throw const BusinessException(BusinessExceptionType.updateTargetNotFound);
    }

    // 新規画像分をアップロード
    final uploadImageIds = await _uploadItemImage(
      uploadImages,
      groupId,
      itemId,
    );

    // 既存画像分の末尾に追加
    final imageIds = images?.map((e) => e.id).toList() ?? List<ImageId>.empty();
    final joinImageIds = imageIds + uploadImageIds;

    // 編集した項目だけを書く。購入状況と登録日時は書かず、
    // 編集中に入った他の人の予約を古い値で上書きしないようにする
    try {
      await docRef.update({
        'imagesPath': joinImageIds.map((e) => e.value).toList(),
        'name': name,
        'wanterName': normalizeWanterName(wanterName),
        'wishRank': wishRank,
        'wishSeason': wishSeason,
        'wishDate': timestampFromDateValue(wishDate),
        'urls': urls,
        'urlThumbnails': urlThumbnails,
        'memo': memo,
        FirestoreColumns.updatedAt.fieldName: FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      // 確認した後に削除された場合
      if (e.code != 'not-found') {
        rethrow;
      }
      throw const BusinessException(BusinessExceptionType.updateTargetNotFound);
    }
  }

  @override
  Future<void> delete({
    required GroupId groupId,
    required ItemId itemId,
  }) async {
    // 子どもは購入詳細へアクセスできないため、クライアントではItemだけを
    // 削除する。対応する購入詳細はonWriteItemがAdmin SDKで削除する。
    await ref
        .read(itemDocumentRefProvider(groupId: groupId, itemId: itemId))
        .delete();
  }

  @override
  Future<List<String>> fetchWanterNameHistories({required GroupId groupId}) =>
      ref
          .watch(wanterNameCollectionRefProvider(groupId: groupId))
          .get()
          .then((snap) => snap.docs.map((doc) => doc.data().name).toList());

  Future<String> _downloadUrl(String path) =>
      ref.read(firebaseStorageProvider).ref(path).getDownloadURL();

  Future<List<ImageId>> _uploadItemImage(
    List<XFile>? uploadImages,
    GroupId groupId,
    ItemId itemId,
  ) {
    return Future.wait<ImageId>(
      uploadImages?.map((e) {
            final path = 'group/$groupId/item/$itemId/${uuid.v4()}';
            return ref
                .read(storageServiceProvider)
                .uploadImage(ImageId(path), e);
          }).toList() ??
          [],
    );
  }
}

/// 画像をURL化する。Storageに無い画像は、一覧全体を失敗させずに飛ばす。
Future<List<ItemImage>> fetchItemImages(
  List<String>? paths,
  Future<String> Function(String path) downloadUrl,
) async {
  final images = await Future.wait(
    (paths ?? const <String>[]).map((path) async {
      try {
        return ItemImage(id: ImageId(path), url: await downloadUrl(path));
      } on FirebaseException catch (e) {
        if (e.code != 'object-not-found') {
          rethrow;
        }
        return null;
      }
    }),
  );
  return images.nonNulls.toList();
}

/// 保存されたURLのいずれかが、正規化した[urls]に含まれるか
bool hasNormalizedUrl(List<String>? saved, Set<String> urls) =>
    saved?.any((url) => urls.contains(normalizeItemUrl(url))) ?? false;

/// ほしい物の検索条件
Filter itemsSearchFilter({
  required AgeGroup ageGroup,
  required ItemsSearchQuery query,
}) {
  final filters = [
    Filter(
      'childViewPurchaseStatus',
      whereIn: childViewStatuses(
        ageGroup,
        query.purchaseStatuses,
      ).map((e) => e.name),
    ),
    if (query.minimumWishRank case final wishRank?)
      Filter('wishRank', isGreaterThanOrEqualTo: wishRank),
    if (query.wanterName case final wanterName?) wanterNameFilter(wanterName),
    // 入力後に消された名前は空文字で保存されている場合がある
    if (query.onlyUnsetWanter)
      Filter.or(
        Filter('wanterName', isNull: true),
        Filter('wanterName', isEqualTo: ''),
      ),
  ];

  return switch (filters) {
    [final filter] => filter,
    [final first, final second] => Filter.and(first, second),
    [final first, final second, final third] => Filter.and(
      first,
      second,
      third,
    ),
    _ => throw StateError('Unexpected number of filters: ${filters.length}'),
  };
}

/// クエリの結果を、購入情報でさらに絞り込む必要があるか
///
/// 大人と子どもの状況が違うのはサプライズの予定 (大人は「購入予定」、子どもは
/// 「未購入」) だけ。大人がその片方だけを選んだ場合は、クエリでは区別できない。
bool needsPurchaseToFilter(AgeGroup ageGroup, List<PurchaseStatus> statuses) =>
    ageGroup == AgeGroup.adult &&
    statuses.contains(PurchaseStatus.notPurchased) !=
        statuses.contains(PurchaseStatus.purchasePlan);

/// クエリで指定する、子どもに見せる状況
///
/// 購入情報で絞り込む場合は、サプライズの予定を含むように「未購入」も読む
List<PurchaseStatus> childViewStatuses(
  AgeGroup ageGroup,
  List<PurchaseStatus> statuses,
) => needsPurchaseToFilter(ageGroup, statuses)
    ? {...statuses, PurchaseStatus.notPurchased}.toList()
    : statuses;

/// ほしい人の名前が一致する条件
///
/// 状況(最大3)との組み合わせは最大9通りで、`in` の上限(30)に収まる。
Filter wanterNameFilter(String wanterName) {
  final variants = nameVariants(wanterName);

  return variants.length == 1
      ? Filter('wanterName', isEqualTo: wanterName)
      : Filter('wanterName', whereIn: variants);
}

/// 一致とみなす名前の候補
///
/// 候補の履歴は全角空白を半角にして保存されるため、姓名の間の空白は
/// どちらで保存されていても一致させる。
List<String> nameVariants(String name) => {
  name,
  name.replaceAll('　', ' '),
  name.replaceAll(' ', '　'),
}.toList();

/// クエリで並べる場合の順序
///
/// ほしい度の絞り込みがある場合は、同じ向きのほしい度を続ける (indexと揃える)。
/// 最後のドキュメントIDは `startAfterDocument` が補う。
List<({String field, bool descending})> itemsOrderBy(ItemsSearchQuery query) {
  final field = switch (query.itemsOrder.key) {
    ItemOrderKey.name => 'name',
    ItemOrderKey.wishRank => 'wishRank',
    ItemOrderKey.createdAt => FirestoreColumns.createdAt.fieldName,
    // アプリで並べる
    ItemOrderKey.wishDate => null,
  };
  if (field == null) {
    return const [];
  }
  final descending = query.itemsOrder.sortOrder == SortOrder.desc;

  return [
    (field: field, descending: descending),
    if (query.minimumWishRank != null && field != 'wishRank')
      (field: 'wishRank', descending: descending),
  ];
}

/// 購入詳細は大人だけが取得する
Future<Map<ItemId, Purchase>> fetchPurchasesForViewer({
  required AgeGroup ageGroup,
  required List<ItemId> itemIds,
  required Future<Map<ItemId, Purchase>> Function(List<ItemId> itemIds) fetch,
}) async => ageGroup == AgeGroup.adult && itemIds.isNotEmpty
    ? await fetch(itemIds)
    : const {};

/// 名前の完全一致で検索できるように、保存する「ほしい人」を整える
String? normalizeWanterName(String? wanterName) {
  final trimmed = wanterName?.trim();
  return (trimmed?.isEmpty ?? true) ? null : trimmed;
}

int compareWishDates(
  DateTime? left,
  DateTime? right, {
  required bool descending,
}) {
  if (left == null) {
    return right == null ? 0 : 1;
  }
  if (right == null) {
    return -1;
  }

  return descending ? right.compareTo(left) : left.compareTo(right);
}
