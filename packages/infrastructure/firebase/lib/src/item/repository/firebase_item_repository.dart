import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cross_file/cross_file.dart';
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
    if (query.itemsOrder.key == ItemOrderKey.wishDate) {
      // アプリで並べるため全件を読む。続きのページは読み直さない
      final sortedDocs = switch (previous) {
        FirestoreSortedCursor(:final rest) => rest,
        _ =>
          (await itemsQuery.get(_fromServer)).docs.toList()..sort(
            (left, right) => compareWishDates(
              left.data().wishDate,
              right.data().wishDate,
              descending: query.itemsOrder.sortOrder == SortOrder.desc,
            ),
          ),
      };
      docs = sortedDocs.take(pageSize).toList();
      totalCount = previous?.totalCount ?? sortedDocs.length;
      if (sortedDocs.length > pageSize) {
        nextCursor = FirestoreSortedCursor(
          rest: sortedDocs.sublist(pageSize),
          totalCount: totalCount,
        );
      }
    } else {
      // 全件数の取得は最初のページだけにする
      totalCount =
          previous?.totalCount ?? (await itemsQuery.count().get()).count ?? 0;
      var pageQuery = itemsQuery;
      for (final (:field, :descending) in itemsOrderBy(query)) {
        pageQuery = pageQuery.orderBy(field, descending: descending);
      }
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

    final purchases = await fetchPurchasesForViewer(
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

    return [
      for (final doc in snapshot.docs)
        if (hasNormalizedUrl(doc.data().urls, urls))
          doc.data().toDomainModel(
            purchaseStatus: ageGroup == AgeGroup.adult
                ? doc.data().purchaseStatus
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
      purchaseStatus: PurchaseStatus.notPurchased,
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
    final prevItem = await ref
        .watch(itemDocumentRefProvider(groupId: groupId, itemId: itemId))
        .get();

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

    // Storageに無い画像は画面に出ず、利用者は消していないため残す
    final missingPaths = await findMissingImagePaths([
      ...?prevItem.data()!.imagesPath?.where(
        (path) => !joinImageIds.contains(ImageId(path)),
      ),
    ], _downloadUrl);

    // Firestore用のモデルに変換
    final docModel = FirestoreItemModel(
      id: itemId.value,
      name: name,
      wishRank: wishRank,
      imagesPath: [...joinImageIds.map((e) => e.value), ...missingPaths],
      memo: memo,
      urls: urls,
      urlThumbnails: urlThumbnails,
      wanterName: normalizeWanterName(wanterName),
      purchaseStatus: prevItem.data()!.purchaseStatus,
      childViewPurchaseStatus: prevItem.data()!.childViewPurchaseStatus,
      wishSeason: wishSeason,
      wishDate: wishDate,
    );

    // 更新
    return ref
        .read(itemDocumentRefProvider(groupId: groupId, itemId: itemId))
        .set(docModel);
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
      final url = await _downloadUrlIfExists(path, downloadUrl);
      return url == null ? null : ItemImage(id: ImageId(path), url: url);
    }),
  );
  return images.nonNulls.toList();
}

/// [paths]のうち、Storageに無いと確認できた画像
///
/// 編集で外した画像の確認に使う。確認できない場合は、利用者の操作どおり外す。
Future<List<String>> findMissingImagePaths(
  List<String> paths,
  Future<String> Function(String path) downloadUrl,
) async {
  final missing = await Future.wait(
    paths.map((path) async {
      try {
        final url = await _downloadUrlIfExists(path, downloadUrl);
        return url == null ? path : null;
      } on FirebaseException {
        return null;
      }
    }),
  );
  return missing.nonNulls.toList();
}

Future<String?> _downloadUrlIfExists(
  String path,
  Future<String> Function(String path) downloadUrl,
) async {
  try {
    return await downloadUrl(path);
  } on FirebaseException catch (e) {
    if (e.code != 'object-not-found') {
      rethrow;
    }
    return null;
  }
}

/// 保存されたURLのいずれかが、正規化した[urls]に含まれるか
bool hasNormalizedUrl(List<String>? saved, Set<String> urls) =>
    saved?.any((url) => urls.contains(normalizeItemUrl(url))) ?? false;

/// ほしい物の検索条件
Filter itemsSearchFilter({
  required AgeGroup ageGroup,
  required ItemsSearchQuery query,
}) {
  final purchaseStatusField = switch (ageGroup) {
    AgeGroup.child => 'childViewPurchaseStatus',
    AgeGroup.adult => 'purchaseStatus',
  };
  final filters = [
    Filter(
      purchaseStatusField,
      whereIn: query.purchaseStatuses.map((e) => e.name),
    ),
    if (query.minimumWishRank case final wishRank?)
      Filter('wishRank', isGreaterThanOrEqualTo: wishRank),
    if (query.wanterName case final wanterName?) _wanterNameFilter(wanterName),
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

/// ほしい人の名前が一致する条件
///
/// 候補の履歴は全角空白を半角にして保存されるため、姓名の間の空白は
/// どちらで保存されていても一致させる。
/// 状況(最大3)との組み合わせは最大9通りで、`in` の上限(30)に収まる。
Filter _wanterNameFilter(String wanterName) {
  final variants = {
    wanterName,
    wanterName.replaceAll('　', ' '),
    wanterName.replaceAll(' ', '　'),
  }.toList();

  return variants.length == 1
      ? Filter('wanterName', isEqualTo: wanterName)
      : Filter('wanterName', whereIn: variants);
}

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
