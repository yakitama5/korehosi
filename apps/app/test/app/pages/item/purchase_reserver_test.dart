import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/item_page.dart';
import 'package:flutter_app/app/pages/item/purchase_page.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart'
    show currentGroupProvider, joinGroupsProvider;
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required Widget page,
    required User user,
    Purchase? purchase,
  }) async {
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);
    final item = Item(
      id: ItemId('item'),
      name: 'bicycle',
      wishRank: 1,
      purchase: purchase,
      purchaseStatus: PurchaseStatus.notPurchased,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ItemDetailProviders.itemProvider.overrideWith((ref) => item),
          authUserProvider.overrideWith((ref) => user),
          itemSearchIndexProvider.overrideWith((ref, arg) => null),
          currentGroupProvider.overrideWith((ref) => null),
          joinGroupsProvider.overrideWith((ref) => null),
          buyerNameSuggestionProvider.overrideWith((ref) => <String>[]),
        ],
        child: MaterialApp(
          locale: const Locale('ja'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: ResponsiveAutoScaleBox(
            child: AppReactiveFormConfig(child: page),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final note = i18n.item.purchasePage.reservedByOther;

  group('item page', () {
    testWidgets('lets the reserver open the purchase', (tester) async {
      await pump(
        tester,
        page: const ItemPage(),
        user: _user('me'),
        purchase: _purchase('me'),
      );

      expect(find.byType(FloatingActionButton), findsOne);
      expect(find.text(note), findsNothing);
    });

    testWidgets('shows another adult only the information', (tester) async {
      await pump(
        tester,
        page: const ItemPage(),
        user: _user('me'),
        purchase: _purchase('other'),
      );

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text(note), findsOne);
    });

    testWidgets('shows a child neither the button nor the note', (
      tester,
    ) async {
      await pump(
        tester,
        page: const ItemPage(),
        user: _user('me', ageGroup: AgeGroup.child),
      );

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text(note), findsNothing);
    });
  });

  group('purchase page', () {
    testWidgets('lets the reserver save and release', (tester) async {
      await pump(
        tester,
        page: const PurchasePage(),
        user: _user('me'),
        purchase: _purchase('me'),
      );

      expect(find.byType(SaveButton), findsOne);
      expect(find.byType(DeleteButton), findsOne);
    });

    testWidgets('has nothing to release before registration', (tester) async {
      await pump(tester, page: const PurchasePage(), user: _user('me'));

      expect(find.byType(SaveButton), findsOne);
      expect(find.byType(DeleteButton), findsNothing);
    });

    testWidgets('does not let another adult edit', (tester) async {
      await pump(
        tester,
        page: const PurchasePage(),
        user: _user('me'),
        purchase: _purchase('other'),
      );

      expect(find.byType(SaveButton), findsNothing);
      expect(find.byType(DeleteButton), findsNothing);
      expect(find.text(note), findsOne);
    });
  });
}

User _user(String id, {AgeGroup ageGroup = AgeGroup.adult}) => User(
  id: UserId(id),
  ageGroup: ageGroup,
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
