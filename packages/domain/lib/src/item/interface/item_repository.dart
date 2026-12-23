import 'package:cross_file/cross_file.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/src/common/value_object/page_info.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'item_repository.g.dart';

/// DI用 (依存性逆転のためドメイン層に定義)
@Riverpod(keepAlive: true)
ItemRepository itemRepository(Ref ref) =>
    // アプリ起動時 or テスト時に `override` することを前提に利用
    throw UnimplementedError();

/// ほしい物を管理するリポジトリ
abstract class ItemRepository {
  /// グループ内のほしいものを検索
  /// [cursor] がない場合は先頭から取得する
  Future<PageInfo<Item>> searchItems({
    ItemsCursor? cursor,
    required int pageSize,
    required GroupId groupId,
    required AgeGroup ageGroup,
    required ItemsSearchQuery query,
  });

  /// グループ内のほしい物を取得
  /// (一意指定)
  Future<Item?> fetchByGroupIdAndItemId({
    required GroupId groupId,
    required ItemId itemId,
    required AgeGroup ageGroup,
  });

  /// いずれかのURLが[urls]と一致するほしい物
  /// [urls]は`normalizeItemUrl`した値。購入詳細と画像は読み込まない。
  Future<List<Item>> findByNormalizedUrls({
    required GroupId groupId,
    required AgeGroup ageGroup,
    required Set<String> urls,
  });

  /// ほしい物を追加
  /// ID項目は任意指定とし、指定されなかったら発番する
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
  });

  /// ほしい物を更新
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
  });

  /// ほしい物を削除
  Future<void> delete({required GroupId groupId, required ItemId itemId});

  /// ほしい人のサジェストリスト
  /// 対象は「だれがほしい？」に入力したことのある人
  Future<List<String>> fetchWanterNameHistories({required GroupId groupId});
}
