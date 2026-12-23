import 'package:packages_domain/item.dart';
import 'package:test/test.dart';

void main() {
  const initial = ItemsSearchQuery.initial;
  final cases = <(String, ItemsSearchQuery, int)>[
    ('the default', initial, 0),
    (
      'the default statuses in another order',
      initial.copyWith(
        purchaseStatuses: [
          PurchaseStatus.purchasePlan,
          PurchaseStatus.notPurchased,
        ],
      ),
      0,
    ),
    (
      'another sort order',
      initial.copyWith(
        itemsOrder: initial.itemsOrder.selectOrderKey(ItemOrderKey.name),
      ),
      0,
    ),
    (
      'fewer statuses',
      initial.copyWith(purchaseStatuses: [PurchaseStatus.notPurchased]),
      1,
    ),
    (
      'all statuses',
      initial.copyWith(purchaseStatuses: PurchaseStatus.values),
      1,
    ),
    ('a zero wish rank', initial.copyWith(minimumWishRank: 0), 1),
    ('a wanter name', initial.copyWith(wanterName: 'Hanako'), 1),
    ('an unset wanter', initial.copyWith(onlyUnsetWanter: true), 1),
    (
      'every filter',
      initial.copyWith(
        purchaseStatuses: [],
        minimumWishRank: 3,
        wanterName: 'Hanako',
      ),
      3,
    ),
  ];

  for (final (name, query, expected) in cases) {
    test('counts $expected active filters for $name', () {
      expect(query.activeFilterCount, expected);
    });
  }
}
