import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/item_page.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';

void main() {
  final cases = <(String, String, String)>[
    ('ja', 'ほしいものの名前', 'ほしい人'),
    ('en', 'Item name', 'Wanted by'),
  ];

  for (final (locale, nameLabel, wanterLabel) in cases) {
    testWidgets('labels the item name and wanter in $locale', (tester) async {
      await LocaleSettings.setLocaleRaw(locale);
      addTearDown(() => LocaleSettings.setLocaleRaw('ja'));
      tester.view.physicalSize = const Size(1200, 4000);
      addTearDown(tester.view.reset);

      final item = Item(
        id: ItemId('item'),
        name: 'bicycle',
        wanterName: 'Taro',
        wishRank: 1,
        purchaseStatus: PurchaseStatus.notPurchased,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      final user = User(
        id: UserId('uid'),
        ageGroup: AgeGroup.child,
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
          ],
          child: MaterialApp(
            locale: Locale(locale),
            supportedLocales: AppLocaleUtils.supportedLocales,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const ResponsiveAutoScaleBox(child: ItemPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Finder labeled(String value) => find.ancestor(
        of: find.text(value),
        matching: find.byType(TextWithLabel),
      );

      expect(
        find.descendant(of: labeled('bicycle'), matching: find.text(nameLabel)),
        findsOne,
      );
      expect(
        find.descendant(of: labeled('Taro'), matching: find.text(wanterLabel)),
        findsOne,
      );
    });
  }
}
