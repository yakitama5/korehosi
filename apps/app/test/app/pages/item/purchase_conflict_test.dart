import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/purchase_page.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/common.dart' show loadingProvider;
import 'package:packages_application/group.dart' show currentGroupProvider;
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';

void main() {
  final messages = i18n.item.purchaseConflict;

  Future<_PurchaseRepository> save(
    WidgetTester tester, {
    required Future<Item?> Function() latest,
    List<User> members = const [],
  }) async {
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);
    final purchases = _PurchaseRepository();
    final router = GoRouter(
      initialLocation: '/items/item/item/purchase',
      routes: [
        GoRoute(
          path: '/items',
          builder: (_, _) => const Text('list page'),
          routes: [
            GoRoute(
              path: 'item/:itemId',
              builder: (_, _) => const Text('detail page'),
              routes: [
                GoRoute(
                  path: 'purchase',
                  builder: (_, _) => const ResponsiveAutoScaleBox(
                    child: AppReactiveFormConfig(child: PurchasePage()),
                  ),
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
          ItemDetailProviders.itemIdProvider.overrideWithValue(ItemId('item')),
          // 画面を開いた時点では未予約
          ItemDetailProviders.itemProvider.overrideWith((ref) => _item()),
          authUserProvider.overrideWith((ref) => _user('me', 'Me')),
          currentGroupProvider.overrideWith((ref) => _group),
          buyerNameSuggestionProvider.overrideWith((ref) => <String>[]),
          groupJoinUsersProvider.overrideWith(
            (ref, arg) => Stream.value(members),
          ),
          purchaseRepositoryProvider.overrideWithValue(purchases),
          itemRepositoryProvider.overrideWithValue(_ItemRepository(latest)),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          // アプリと同様に、ローディング状態を購読しておく
          builder: (_, child) => Consumer(
            builder: (_, ref, _) {
              ref.watch(loadingProvider);
              return child!;
            },
          ),
          locale: const Locale('ja'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SaveButton));
    await tester.pumpAndSettle();

    return purchases;
  }

  testWidgets('names the buyer and opens the detail', (tester) async {
    final purchases = await save(
      tester,
      latest: () async => _item(purchase: _purchase(buyerName: 'Mother')),
    );

    expect(find.text(messages.reservedBy(name: 'Mother')), findsOne);
    await tester.tap(find.text(messages.showDetail));
    await tester.pumpAndSettle();

    expect(find.text('detail page'), findsOne);
    expect(purchases.added, 1);
    expect(purchases.updated, 0);
  });

  testWidgets('uses the member name and goes back to the list', (
    tester,
  ) async {
    final purchases = await save(
      tester,
      latest: () async => _item(purchase: _purchase()),
      members: [_user('other', 'Father')],
    );

    expect(find.text(messages.reservedBy(name: 'Father')), findsOne);
    await tester.tap(find.text(messages.backToList));
    await tester.pumpAndSettle();

    expect(find.text('list page'), findsOne);
    expect(purchases.updated, 0);
  });

  testWidgets('does not name the user for their own reservation', (
    tester,
  ) async {
    await save(
      tester,
      latest: () async => _item(
        purchase: _purchase(buyerName: 'Me', uid: 'me'),
      ),
    );

    expect(find.text(messages.reservedByYou), findsOne);
    expect(find.text(messages.reservedBy(name: 'Me')), findsNothing);
  });

  testWidgets('works without any buyer name', (tester) async {
    await save(tester, latest: () async => _item(purchase: _purchase()));

    expect(find.text(messages.reserved), findsOne);
  });

  testWidgets('offers only the list for a deleted item', (tester) async {
    await save(tester, latest: () async => null);

    expect(find.text(messages.deleted), findsOne);
    expect(find.text(messages.showDetail), findsNothing);
    await tester.tap(find.text(messages.backToList));
    await tester.pumpAndSettle();

    expect(find.text('list page'), findsOne);
  });

  testWidgets('tells that the status changed again', (tester) async {
    await save(tester, latest: () async => _item());

    expect(find.text(messages.changed), findsOne);
  });

  testWidgets('falls back when the latest status is unavailable', (
    tester,
  ) async {
    await save(tester, latest: () async => throw Exception('offline'));

    expect(find.text(messages.unknown), findsOne);
    expect(find.text(messages.showDetail), findsOne);
  });
}

final _group = Group(
  id: GroupId('family'),
  name: 'Family',
  joinUids: [UserId('me'), UserId('other')],
  ownerUid: UserId('me'),
  premium: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

User _user(String id, String name) => User(
  id: UserId(id),
  name: name,
  ageGroup: AgeGroup.adult,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Item _item({Purchase? purchase}) => Item(
  id: ItemId('item'),
  name: 'bicycle',
  wishRank: 1,
  purchase: purchase,
  purchaseStatus: PurchaseStatus.notPurchased,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Purchase _purchase({String? buyerName, String uid = 'other'}) => Purchase(
  id: PurchaseId('item'),
  buyerName: buyerName,
  surprise: true,
  uid: uid,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _PurchaseRepository extends Fake implements PurchaseRepository {
  int added = 0;
  int updated = 0;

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
    added++;
    return Future.error(
      const BusinessException(BusinessExceptionType.purchaseAlreadyReserved),
    );
  }

  @override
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
  }) async => updated++;
}

class _ItemRepository extends Fake implements ItemRepository {
  _ItemRepository(this.latest);

  final Future<Item?> Function() latest;

  @override
  Future<Item?> fetchByGroupIdAndItemId({
    required GroupId groupId,
    required ItemId itemId,
    required AgeGroup ageGroup,
  }) => latest();
}
