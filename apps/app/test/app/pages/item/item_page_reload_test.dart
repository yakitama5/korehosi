import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/item_detail_pager.dart';
import 'package:flutter_app/app/pages/item/item_page.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/common.dart' show loadingProvider;
import 'package:packages_application/group.dart'
    show
        CurrentGroupId,
        currentGroupIdProvider,
        currentGroupProvider,
        joinGroupsProvider;
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';

/// 詳細の表示中に、実際のProviderが再読み込みされる場合の確認
void main() {
  final reserve = i18n.item.itemPage.reserve;
  final submit = find.widgetWithText(FilledButton, reserve);
  final fab = find.byType(FloatingActionButton);

  late GoRouter router;

  Future<_Store> pump(
    WidgetTester tester, {
    bool hideReserved = false,
  }) async {
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);
    final store = _Store(hideReserved: hideReserved);
    router = GoRouter(
      initialLocation: '/items/item/a',
      routes: [
        GoRoute(
          path: '/items',
          builder: (_, _) => const Text('list page'),
          routes: [
            GoRoute(
              path: 'item/:itemId',
              builder: (_, state) => ProviderScope(
                overrides: [
                  ItemDetailProviders.itemIdProvider.overrideWithValue(
                    ItemId(state.pathParameters['itemId']!),
                  ),
                ],
                child: const ResponsiveAutoScaleBox(child: ItemPage()),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authUserProvider.overrideWith((ref) => _user),
          currentGroupIdProvider.overrideWith(_CurrentGroupId.new),
          currentGroupProvider.overrideWith((ref) => _group),
          joinGroupsProvider.overrideWith((ref) => null),
          itemRepositoryProvider.overrideWithValue(store),
          purchaseRepositoryProvider.overrideWithValue(
            _PurchaseRepository(store),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ja'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (_, child) => Consumer(
            builder: (_, ref, _) {
              ref.watch(loadingProvider);
              return child!;
            },
          ),
        ),
      ),
    );
    await _settle(tester);

    return store;
  }

  Future<void> swipeToC(WidgetTester tester) async {
    for (var i = 0; i < 2; i++) {
      await tester.fling(
        find.byType(ItemDetailPager),
        const Offset(-600, 0),
        2000,
      );
      await _settle(tester);
    }
    expect(find.widgetWithText(AppBar, 'name-c'), findsOne);
  }

  for (final hideReserved in [false, true]) {
    testWidgets('stays on the swiped item after reserving '
        '(filtered out: $hideReserved)', (tester) async {
      final store = await pump(tester, hideReserved: hideReserved);
      await swipeToC(tester);

      await tester.tap(fab);
      await _settle(tester);
      await tester.tap(submit);
      await _settle(tester);

      expect(store.purchases.keys, ['c']);
      expect(find.widgetWithText(AppBar, 'name-c'), findsOne);
      expect(find.widgetWithText(AppBar, 'name-a'), findsNothing);
      expect(find.widgetWithText(FloatingActionButton, reserve), findsNothing);
    });
  }

  testWidgets('shows the item of a newly opened route', (tester) async {
    await pump(tester);

    // 詳細の表示中に、通知などで別の欲しい物を開く
    router.go('/items/item/c');
    await _settle(tester);

    expect(find.widgetWithText(AppBar, 'name-c'), findsOne);
    expect(find.widgetWithText(AppBar, 'name-a'), findsNothing);
  });

  testWidgets('shows the conflict after a reload behind the sheet', (
    tester,
  ) async {
    final store = await pump(tester);
    await tester.tap(fab);
    await _settle(tester);

    store.purchases['a'] = _purchase('a', 'other');
    ProviderScope.containerOf(tester.element(submit))
      ..invalidate(itemProvider)
      ..invalidate(searchAllItemsProvider);
    await _settle(tester);
    await tester.tap(submit);
    await _settle(tester);

    expect(find.text(i18n.item.purchaseConflict.title), findsOne);
  });
}

class _CurrentGroupId extends CurrentGroupId {
  @override
  GroupId build() => GroupId('family');
}

final _user = User(
  id: UserId('me'),
  name: 'Me',
  ageGroup: AgeGroup.adult,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final _group = Group(
  id: GroupId('family'),
  name: 'Family',
  joinUids: [UserId('me')],
  ownerUid: UserId('me'),
  premium: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Purchase _purchase(String itemId, String uid) => Purchase(
  id: PurchaseId(itemId),
  surprise: true,
  uid: uid,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

/// 再読み込み中の状態も描画されるように、応答を遅らせる
Future<T> _delayed<T>(T Function() value) =>
    Future.delayed(const Duration(milliseconds: 300), value);

/// 描画の予定がない待機中も時間を進める
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

class _Store extends Fake implements ItemRepository {
  _Store({required this.hideReserved});

  /// 予約した項目が一覧の絞り込みから外れるか
  final bool hideReserved;
  final purchases = <String, Purchase>{};

  Item _item(String id) => Item(
    id: ItemId(id),
    name: 'name-$id',
    wishRank: 1,
    purchase: purchases[id],
    purchaseStatus: PurchaseStatus.notPurchased,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  @override
  Future<Item?> fetchByGroupIdAndItemId({
    required GroupId groupId,
    required ItemId itemId,
    required AgeGroup ageGroup,
  }) => _delayed(() => _item(itemId.value));

  @override
  Future<PageInfo<Item>> searchItems({
    required int page,
    required int pageSize,
    required GroupId groupId,
    required AgeGroup ageGroup,
    required ItemsSearchQuery query,
  }) => _delayed(() {
    final items = [
      for (final id in ['a', 'b', 'c'])
        if (!hideReserved || !purchases.containsKey(id)) _item(id),
    ];
    return PageInfo(items: items, totalCount: items.length);
  });
}

class _PurchaseRepository extends Fake implements PurchaseRepository {
  _PurchaseRepository(this.store);

  final _Store store;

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
  }) => _delayed(() {
    if (store.purchases.containsKey(itemId.value)) {
      throw const BusinessException(
        BusinessExceptionType.purchaseAlreadyReserved,
      );
    }
    store.purchases[itemId.value] = _purchase(itemId.value, userId.value);
  });
}
