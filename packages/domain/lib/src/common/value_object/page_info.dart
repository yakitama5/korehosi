import 'package:packages_domain/src/item/value_object/items_cursor.dart';

class PageInfo<T> {
  const PageInfo({
    required this.items,
    required this.totalCount,
    this.nextCursor,
  });

  PageInfo.empty() : items = List.empty(), totalCount = 0, nextCursor = null;

  final List<T> items;
  final int totalCount;

  /// 次のページの開始位置。続きがない場合は`null`
  final ItemsCursor? nextCursor;
}
