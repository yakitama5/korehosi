import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_app/app/pages/item/components/items_view.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart' show currentGroupProvider;
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart' show Group, GroupId;
import 'package:packages_domain/user.dart';

void main() {
  for (final (layout, scale) in [
    (ViewLayout.grid, 1.0),
    (ViewLayout.grid, 2.0),
    (ViewLayout.list, 1.0),
    (ViewLayout.list, 2.0),
  ]) {
    testWidgets('$layout x$scale shows only the message and retries', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 2000);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      var loads = 0;

      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            searchItemsProvider(page: 1).overrideWith((ref) {
              loads++;
              throw Exception(
                '[failed-precondition] The query requires an index. '
                'https://console.firebase.google.com/project/secret',
              );
            }),
            authUserProvider.overrideWith((ref) => null),
            currentGroupProvider.overrideWith(
              (ref) => Group(
                id: GroupId('group'),
                name: 'group',
                joinUids: const [],
                ownerUid: UserId('uid'),
                premium: false,
                createdAt: DateTime(2026),
                updatedAt: DateTime(2026),
              ),
            ),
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

      final message = i18n.item.itemsPage.loadError;
      expect(find.text(message), findsOne);
      expect(find.textContaining('http'), findsNothing);
      expect(find.textContaining('failed-precondition'), findsNothing);
      if (layout == ViewLayout.grid) {
        // 文言が途中で切れない
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(message),
        );
        expect(
          paragraph.size.height,
          greaterThanOrEqualTo(
            paragraph.getMaxIntrinsicHeight(paragraph.size.width),
          ),
        );
      }

      final before = loads;
      await tester.tap(
        find.text(switch (layout) {
          ViewLayout.grid => message,
          ViewLayout.list => i18n.item.itemsPage.retry,
        }),
      );
      await tester.pumpAndSettle();

      expect(loads, greaterThan(before));
      expect(tester.takeException(), isNull);
    });
  }
}
