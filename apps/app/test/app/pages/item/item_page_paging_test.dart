import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/item_detail_pager.dart';
import 'package:flutter_app/app/pages/item/item_page.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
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

/// 詳細が一覧の必要なページだけを読むことの確認
void main() {
  Future<_Store> pump(WidgetTester tester, String itemId) async {
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);
    final store = _Store();

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authUserProvider.overrideWith((ref) => _user),
          currentGroupIdProvider.overrideWith(_CurrentGroupId.new),
          currentGroupProvider.overrideWith((ref) => null),
          joinGroupsProvider.overrideWith((ref) => null),
          itemRepositoryProvider.overrideWithValue(store),
        ],
        child: MaterialApp(
          locale: const Locale('ja'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: ProviderScope(
            overrides: [
              ItemDetailProviders.itemIdProvider.overrideWithValue(
                ItemId(itemId),
              ),
            ],
            child: const ResponsiveAutoScaleBox(child: ItemPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    return store;
  }

  Finder title(String id) => find.widgetWithText(AppBar, 'name-$id');

  Future<void> swipe(WidgetTester tester) async {
    // 画面幅の半分を超えて、隣の1件へ移る
    await tester.drag(find.byType(ItemDetailPager), const Offset(-300, 0));
    await tester.pumpAndSettle();
  }

  testWidgets('reads only the first page when opened', (tester) async {
    final store = await pump(tester, '2');

    expect(title('2'), findsOne);
    expect(store.offsets, [0]);
  });

  testWidgets('reads only the next page to move past the tenth', (
    tester,
  ) async {
    final store = await pump(tester, '9');

    await swipe(tester);

    expect(title('10'), findsOne);
    expect(store.offsets, [0, 10]);
  });

  testWidgets('keeps the app bar when the next item is gone', (tester) async {
    final store = await pump(tester, '9');

    // 件数を取得した後に、後ろの欲しい物が削除された
    store.deletedAfterCount = true;
    ProviderScope.containerOf(
      tester.element(find.byType(ItemDetailPager)),
    ).invalidate(searchItemsProvider(page: 2));
    await tester.pumpAndSettle();
    await swipe(tester);

    expect(find.byType(AppBar), findsOne);
    expect(title('10'), findsNothing);
  });

  testWidgets('stays on the item when the order changes', (tester) async {
    final store = await pump(tester, '2');

    store.ids = ['new', ...store.ids];
    ProviderScope.containerOf(
      tester.element(find.byType(ItemDetailPager)),
    ).invalidate(searchItemsProvider);
    await tester.pumpAndSettle();

    expect(title('2'), findsOne);
    await swipe(tester);
    expect(title('3'), findsOne);
  });

  testWidgets('shows a single item outside the loaded pages', (tester) async {
    final store = await pump(tester, '20');

    expect(title('20'), findsOne);
    expect(find.byType(ItemDetailPager), findsNothing);
    expect(store.offsets, [0]);
  });
}

class _CurrentGroupId extends CurrentGroupId {
  @override
  GroupId build() => GroupId('family');
}

final _user = User(
  id: UserId('me'),
  ageGroup: AgeGroup.child,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Item _item(String id) => Item(
  id: ItemId(id),
  name: 'name-$id',
  wishRank: 1,
  purchaseStatus: PurchaseStatus.notPurchased,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _Cursor implements ItemsCursor {
  const _Cursor(this.offset);

  final int offset;
}

class _Store extends Fake implements ItemRepository {
  List<String> ids = [for (var i = 0; i < 25; i++) '$i'];
  final offsets = <int>[];
  bool deletedAfterCount = false;

  @override
  Future<Item?> fetchByGroupIdAndItemId({
    required GroupId groupId,
    required ItemId itemId,
    required AgeGroup ageGroup,
  }) async => _item(itemId.value);

  @override
  Future<PageInfo<Item>> searchItems({
    ItemsCursor? cursor,
    required int pageSize,
    required GroupId groupId,
    required AgeGroup ageGroup,
    required ItemsSearchQuery query,
  }) async {
    final start = (cursor as _Cursor?)?.offset ?? 0;
    offsets.add(start);
    final page = start > 0 && deletedAfterCount
        ? <String>[]
        : ids.skip(start).take(pageSize).toList();

    return PageInfo(
      items: page.map(_item).toList(),
      totalCount: ids.length,
      nextCursor: page.length < pageSize ? null : _Cursor(start + pageSize),
    );
  }
}
