import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:infrastructure_firebase/src/item/model/firestore_item_model.dart';
import 'package:packages_domain/item.dart';

/// Firestoreの一覧の続きを読み込む位置
sealed class FirestoreItemsCursor implements ItemsCursor {
  const FirestoreItemsCursor({required this.totalCount});

  /// 最初のページで取得した件数
  final int totalCount;
}

/// クエリで並べる場合は、最後に読んだドキュメントから続ける
class FirestoreQueryCursor extends FirestoreItemsCursor {
  const FirestoreQueryCursor({
    required this.last,
    required super.totalCount,
  });

  final DocumentSnapshot<FirestoreItemModel> last;
}

/// アプリで並べる・絞り込む場合は、最初に読んだ残りを引き継ぐ
class FirestoreSortedCursor extends FirestoreItemsCursor {
  const FirestoreSortedCursor({
    required this.rest,
    required super.totalCount,
    this.purchases,
  });

  final List<QueryDocumentSnapshot<FirestoreItemModel>> rest;

  /// 絞り込みに使った購入情報。表示にも使う。絞り込んでいなければ null
  final Map<ItemId, Purchase>? purchases;
}
