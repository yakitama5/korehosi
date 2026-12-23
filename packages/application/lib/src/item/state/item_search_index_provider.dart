import 'package:packages_application/src/item/config/items_page_config.dart';
import 'package:packages_application/src/item/state/search_items_provider.dart';
import 'package:packages_domain/item.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'item_search_index_provider.g.dart';

/// 読み込み済の検索結果の中での欲しいものの位置。見つからない場合は`null`
///
/// 位置を調べるために新しいページを読み込むことはない。
/// 1ページ目だけは一覧が読み込むため監視する。
@riverpod
int? itemSearchIndex(Ref ref, {required ItemId itemId}) {
  for (var page = 1; ; page++) {
    final provider = searchItemsProvider(page: page);
    if (page > 1 && !ref.read(provider.exists)) {
      return null;
    }

    final data = ref.watch(provider).value;
    if (data == null) {
      return null;
    }
    final index = data.items.indexWhere((item) => item.id == itemId);
    if (index >= 0) {
      return (page - 1) * itemsPageConfig.pageSize + index;
    }
    if (data.nextCursor == null) {
      return null;
    }
  }
}
