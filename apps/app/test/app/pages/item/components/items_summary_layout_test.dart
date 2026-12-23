import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/items_card.dart';
import 'package:flutter_app/app/pages/item/components/items_list_tile.dart';
import 'package:flutter_app/app/pages/item/components/items_view.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart' show currentGroupProvider;
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/i18n.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart' show Group, GroupId;
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';

void main() {
  final statusCases = <(PurchaseStatus, IconData)>[
    (PurchaseStatus.notPurchased, Icons.remove_shopping_cart_outlined),
    (PurchaseStatus.purchasePlan, Icons.shopping_cart_outlined),
    (PurchaseStatus.purchased, Icons.shopping_cart),
  ];

  for (final layout in ViewLayout.values) {
    group('$layout', () {
      for (final (status, icon) in statusCases) {
        testWidgets('shows the wanter and $status to a child', (tester) async {
          await _pumpTile(
            tester,
            layout,
            // 子どもは購入情報を持たず、状況の投影値だけを持つ
            _item(wanterName: 'Hanako', status: status),
          );

          final text = commonI18n.kEnum.purchaseStatus(context: status);
          expect(find.text('Hanako'), findsOne);
          expect(find.text(text), findsOne);
          expect(find.byIcon(icon), findsOne);
          expect(find.textContaining('¥'), findsNothing);
          expect(
            find.bySemanticsLabel(RegExp('ほしい人: Hanako')),
            findsOne,
          );
          expect(
            find.bySemanticsLabel(RegExp('ステータス: $text')),
            findsOne,
          );
        });
      }

      for (final wanterName in [null, '', ' 　']) {
        testWidgets('shows unset for wanter "$wanterName"', (tester) async {
          await _pumpTile(tester, layout, _item(wanterName: wanterName));

          expect(find.text(commonI18n.common.unset), findsOne);
        });
      }

      testWidgets('does not show the buyer name to an adult', (tester) async {
        await _pumpTile(
          tester,
          layout,
          _item(
            purchase: _purchase(price: 100, buyerName: 'Buyer'),
            status: PurchaseStatus.purchasePlan,
          ),
        );

        expect(find.textContaining('Buyer'), findsNothing);
        expect(find.text('¥100'), findsOne);
      });
    });
  }

  for (final layout in ViewLayout.values) {
    for (final width in [320.0, 393.0, 834.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('$layout does not overflow at $width x$scale', (
          tester,
        ) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, 2000);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);

          final item = _item(
            name: 'とても長いほしいものの名前' * 5,
            wanterName: 'とても長いほしい人の名前' * 5,
            purchase: _purchase(price: 123456789),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                searchItemsProvider(page: 1).overrideWith(
                  (ref) => PageInfo(items: [item], totalCount: 1),
                ),
                authUserProvider.overrideWith((ref) => _adult),
                currentGroupProvider.overrideWith((ref) => _group),
              ],
              child: MaterialApp(
                locale: const Locale('ja'),
                supportedLocales: AppLocaleUtils.supportedLocales,
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                home: Scaffold(
                  body: CustomScrollView(
                    slivers: [ItemsView(viewLayout: layout)],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.textContaining('¥'), findsOne);
        });
      }
    }
  }

  for (final layout in ViewLayout.values) {
    testWidgets('$layout reserve button stays tappable', (tester) async {
      var reserved = 0;
      var tapped = 0;
      await _pumpTile(
        tester,
        layout,
        _item(name: 'long name ' * 10, wanterName: 'long wanter ' * 10),
        onTap: () => tapped++,
        onReserve: () => reserved++,
      );

      await tester.tap(find.byIcon(Icons.add_shopping_cart));

      expect(reserved, 1);
      expect(tapped, 0);
    });
  }
}

Future<void> _pumpTile(
  WidgetTester tester,
  ViewLayout layout,
  Item item, {
  VoidCallback? onTap,
  VoidCallback? onReserve,
}) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: switch (layout) {
        ViewLayout.grid => SizedBox(
          width: 200,
          height: 300,
          child: ItemsCard(item: item, onTap: onTap, onReserve: onReserve),
        ),
        ViewLayout.list => ItemsListTile(
          item: item,
          onTap: onTap,
          onReserve: onReserve,
        ),
      },
    ),
  ),
);

final _group = Group(
  id: GroupId('group'),
  name: 'group',
  joinUids: const [],
  ownerUid: UserId('uid'),
  premium: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final _adult = User(
  id: UserId('uid'),
  ageGroup: AgeGroup.adult,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Item _item({
  String name = 'item name',
  String? wanterName,
  PurchaseStatus status = PurchaseStatus.notPurchased,
  Purchase? purchase,
}) => Item(
  id: ItemId('item'),
  name: name,
  wanterName: wanterName,
  wishRank: 3,
  purchase: purchase,
  purchaseStatus: status,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Purchase _purchase({int? price, String? buyerName}) => Purchase(
  id: PurchaseId('item'),
  price: price,
  buyerName: buyerName,
  surprise: false,
  uid: 'uid',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);
