import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/items_view.dart';
import 'package:flutter_app/app/pages/item/item_page.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/common.dart' show loadingProvider;
import 'package:packages_application/group.dart'
    show currentGroupProvider, joinGroupsProvider;
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';

void main() {
  final reserve = i18n.item.itemPage.reserve;

  Future<_PurchaseRepository> pump(
    WidgetTester tester, {
    ViewLayout? layout,
    AgeGroup ageGroup = AgeGroup.adult,
    Purchase? purchase,
    List<Future<void> Function()> results = const [],
  }) async {
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);
    final item = _item(purchase);
    final purchases = _PurchaseRepository([...results]);
    final router = GoRouter(
      initialLocation: '/items',
      routes: [
        GoRoute(
          path: '/items',
          builder: (_, _) => ResponsiveAutoScaleBox(
            child: layout == null
                ? const ItemPage()
                : Scaffold(
                    body: CustomScrollView(
                      slivers: [ItemsView(viewLayout: layout)],
                    ),
                  ),
          ),
          routes: [
            GoRoute(
              path: 'item/:itemId',
              builder: (_, _) => const Text('detail page'),
              routes: [
                GoRoute(
                  path: 'purchase',
                  builder: (_, _) => const Text('purchase page'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ItemDetailProviders.itemProvider.overrideWith((ref) => item),
          searchItemsProvider.overrideWith(
            (ref, arg) => PageInfo(items: [item], totalCount: 1),
          ),
          itemSearchIndexProvider.overrideWith((ref, arg) => null),
          authUserProvider.overrideWith((ref) => _user(ageGroup)),
          currentGroupProvider.overrideWith((ref) => _group),
          joinGroupsProvider.overrideWith((ref) => null),
          purchaseRepositoryProvider.overrideWithValue(purchases),
          itemRepositoryProvider.overrideWithValue(
            _ItemRepository(_item(_purchase('other'))),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ja'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          // アプリと同様に、ローディング状態を購読しておく
          builder: (_, child) => Consumer(
            builder: (_, ref, _) {
              ref.watch(loadingProvider);
              return child!;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    return purchases;
  }

  // 一覧は下位のアイコンボタン、詳細はFAB
  Finder entry(ViewLayout? layout) => layout == null
      ? find.widgetWithText(FloatingActionButton, reserve)
      : find.byTooltip(reserve);
  final submit = find.widgetWithText(FilledButton, reserve);

  for (final layout in [ViewLayout.list, ViewLayout.grid, null]) {
    final name = layout?.name ?? 'detail';

    testWidgets('$name: adults can reserve an unreserved item', (
      tester,
    ) async {
      await pump(tester, layout: layout);

      expect(entry(layout), findsOne);
    });

    testWidgets('$name: children cannot reserve', (tester) async {
      await pump(tester, layout: layout, ageGroup: AgeGroup.child);

      expect(entry(layout), findsNothing);
    });

    testWidgets('$name: a reserved item cannot be reserved', (tester) async {
      await pump(tester, layout: layout, purchase: _purchase('other'));

      expect(entry(layout), findsNothing);
    });
  }

  testWidgets('reserves as a surprise by default', (tester) async {
    final purchases = await pump(tester, layout: ViewLayout.list);

    await tester.tap(entry(ViewLayout.list));
    await tester.pumpAndSettle();
    expect(find.text('Me'), findsOne);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(purchases.requests, [(buyerName: 'Me', surprise: true)]);
    expect(submit, findsNothing);
  });

  testWidgets('can turn the surprise off', (tester) async {
    final purchases = await pump(tester);

    await tester.tap(entry(null));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(purchases.requests, [(buyerName: 'Me', surprise: false)]);
  });

  testWidgets('sends only once and stays open while sending', (tester) async {
    final pending = Completer<void>();
    final purchases = await pump(
      tester,
      layout: ViewLayout.grid,
      results: [() => pending.future],
    );
    await tester.tap(entry(ViewLayout.grid));
    await tester.pumpAndSettle();

    await tester.tap(submit);
    await tester.tap(submit, warnIfMissed: false);
    await tester.pump();
    final button = find.byType(FilledButton);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOne);
    await tester.tapAt(const Offset(10, 10));
    await tester.pump(const Duration(seconds: 1));
    expect(button, findsOne);

    pending.complete();
    await tester.pumpAndSettle();

    expect(purchases.requests, hasLength(1));
    expect(button, findsNothing);
  });

  testWidgets('shows the conflict dialog', (tester) async {
    await pump(
      tester,
      layout: ViewLayout.list,
      results: [
        () async => throw const BusinessException(
          BusinessExceptionType.purchaseAlreadyReserved,
        ),
      ],
    );
    await tester.tap(entry(ViewLayout.list));
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(submit, findsNothing);
    expect(find.text(i18n.item.purchaseConflict.title), findsOne);
    await tester.tap(find.text(i18n.item.purchaseConflict.showDetail));
    await tester.pumpAndSettle();
    expect(find.text('detail page'), findsOne);
  });

  testWidgets('can retry after a failure', (tester) async {
    final purchases = await pump(
      tester,
      results: [() async => throw Exception('offline')],
    );
    await tester.tap(entry(null));
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.textContaining('offline'), findsOne);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(purchases.requests, hasLength(2));
    expect(submit, findsNothing);
  });

  testWidgets('can be closed after an unexpected error', (tester) async {
    await pump(tester, results: [() async => throw StateError('broken')]);
    await tester.tap(entry(null));
    await tester.pumpAndSettle();
    // 捕捉しない`Error`はZoneへ通知される
    final errors = <Object>[];
    await runZonedGuarded(() async {
      await tester.tap(submit);
      await tester.pumpAndSettle();
    }, (error, _) => errors.add(error));

    expect(errors.single, isStateError);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(submit, findsNothing);
  });

  testWidgets('keeps the way to enter the details', (tester) async {
    final purchases = await pump(tester);
    await tester.tap(entry(null));
    await tester.pumpAndSettle();
    await tester.tap(find.text(i18n.item.reserveSheet.detail));
    await tester.pumpAndSettle();

    expect(find.text('purchase page'), findsOne);
    expect(purchases.requests, isEmpty);
  });
}

final _group = Group(
  id: GroupId('family'),
  name: 'Family',
  joinUids: [UserId('me')],
  ownerUid: UserId('me'),
  premium: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

User _user(AgeGroup ageGroup) => User(
  id: UserId('me'),
  name: 'Me',
  ageGroup: ageGroup,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Item _item(Purchase? purchase) => Item(
  id: ItemId('item'),
  name: 'bicycle',
  wishRank: 1,
  purchase: purchase,
  purchaseStatus: PurchaseStatus.notPurchased,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Purchase _purchase(String uid) => Purchase(
  id: PurchaseId('item'),
  surprise: true,
  uid: uid,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _PurchaseRepository extends Fake implements PurchaseRepository {
  _PurchaseRepository(this.results);

  final List<Future<void> Function()> results;
  final requests = <({String? buyerName, bool surprise})>[];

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
  }) {
    requests.add((buyerName: buyerName, surprise: surprise));
    return results.isEmpty ? Future.value() : results.removeAt(0)();
  }
}

class _ItemRepository extends Fake implements ItemRepository {
  _ItemRepository(this.latest);

  final Item latest;

  @override
  Future<Item?> fetchByGroupIdAndItemId({
    required GroupId groupId,
    required ItemId itemId,
    required AgeGroup ageGroup,
  }) async => latest;
}
