import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'purchase_repository.g.dart';

/// DI用 (依存性逆転のためドメイン層に定義)
@Riverpod(keepAlive: true)
PurchaseRepository purchaseRepository(Ref ref) =>
    // アプリ起動時 or テスト時に `override` することを前提に利用
    throw UnimplementedError();

/// 欲しい物の購入情報に関するリポジトリ
abstract class PurchaseRepository {
  /// 欲しい物の購入情報を取得
  /// (更新 および 大人参照用の情報)
  Future<Purchase?> fetchByItemId({
    required GroupId groupId,
    required ItemId itemId,
  });

  /// 複数の欲しい物の購入情報をまとめて取得する
  /// 購入情報がない欲しい物は含まない
  Future<Map<ItemId, Purchase>> fetchByItemIds({
    required GroupId groupId,
    required List<ItemId> itemIds,
  });

  /// 購入情報を追加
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
  });

  /// 購入情報を更新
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
  });

  /// 購入情報を削除
  Future<void> delete({required GroupId groupId, required ItemId itemId});

  /// かった人の履歴を取得する
  /// 対象は「かった人」に入力したことのある人
  Future<List<String>> fetchBuyerNameHistories({required GroupId groupId});
}
