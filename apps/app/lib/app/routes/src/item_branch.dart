part of 'routes_data.dart';

final _itemNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'ITEM');

const itemBranch = TypedStatefulShellBranch<BranchItemsData>(
  routes: [
    TypedGoRoute<ItemsRouteData>(
      path: ItemsRouteData.path,
      routes: [
        TypedGoRoute<ItemRouteData>(
          path: ItemRouteData.path,
          routes: [
            TypedGoRoute<ItemEditRouteData>(path: ItemEditRouteData.path),
            TypedGoRoute<PurchaseRouteData>(path: PurchaseRouteData.path),
          ],
        ),
        TypedGoRoute<ItemCreateRouteData>(path: ItemCreateRouteData.path),
      ],
    ),
  ],
);

class BranchItemsData extends StatefulShellBranchData {
  const BranchItemsData();
}

class ItemsRouteData extends GoRouteData with $ItemsRouteData {
  const ItemsRouteData();

  static final GlobalKey<NavigatorState> $navigatorKey = _itemNavigatorKey;
  static const path = '/items';

  @override
  Widget build(BuildContext context, GoRouterState state) => const ItemsPage();
}

class ItemRouteData extends GoRouteData with $ItemRouteData {
  const ItemRouteData(this.itemId);

  static const path = 'item/:itemId';

  final String itemId;

  @override
  Widget build(BuildContext context, GoRouterState state) => ProviderScope(
    overrides: [
      // 欲しい物のIDだけを指定
      // 明細は依存Providerが勝手に処理してくれる
      ItemDetailProviders.itemIdProvider.overrideWithValue(ItemId(itemId)),
    ],
    child: const ItemPage(),
  );
}

class PurchaseRouteData extends GoRouteData with $PurchaseRouteData {
  const PurchaseRouteData(this.itemId);

  static const path = 'purchase';

  final String itemId;

  @override
  Widget build(BuildContext context, GoRouterState state) => ProviderScope(
    overrides: [
      // 欲しい物のIDだけを指定
      // 明細は依存Providerが勝手に処理してくれる
      ItemDetailProviders.itemIdProvider.overrideWithValue(ItemId(itemId)),
    ],
    child: const PurchasePage(),
  );
}

class ItemCreateRouteData extends GoRouteData with $ItemCreateRouteData {
  const ItemCreateRouteData({this.$extra});

  static const path = 'edit';

  /// 他アプリからの共有で開く場合の受信ID。
  /// URLは端末の状態保存に残さないよう、ここでは渡さない。
  final String? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final shareId = $extra == null ? null : IncomingShareId($extra!);
    return MaterialPage(
      child: ProviderScope(
        // 同じ画面を別の受信で開き直した場合に作り直す
        key: ValueKey(shareId),
        overrides: [
          // 欲しい物のIDだけを指定
          // 明細は依存Providerが勝手に処理してくれる
          ItemDetailProviders.itemIdProvider.overrideWithValue(null),
        ],
        child: ItemEditPage(shareId: shareId),
      ),
      fullscreenDialog: true,
    );
  }
}

class ItemEditRouteData extends GoRouteData with $ItemEditRouteData {
  const ItemEditRouteData(this.itemId);

  static const path = 'edit';

  final String itemId;

  @override
  Page<void> buildPage(
    BuildContext context,
    GoRouterState state,
  ) => MaterialPage(
    child: ProviderScope(
      overrides: [
        // 欲しい物のIDだけを指定
        // 明細は依存Providerが勝手に処理してくれる
        ItemDetailProviders.itemIdProvider.overrideWithValue(ItemId(itemId)),
      ],
      child: const ItemEditPage(),
    ),
    fullscreenDialog: true,
  );
}
