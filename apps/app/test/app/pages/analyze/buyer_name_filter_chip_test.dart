import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/analyze/components/buyer_name_filter_chip.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_domain/user.dart';

void main() {
  Future<void> pumpChip(WidgetTester tester, AgeGroup ageGroup) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authUserProvider.overrideWith(
            (ref) => User(
              id: UserId('me'),
              ageGroup: ageGroup,
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            ),
          ),
          buyerNameSuggestionProvider.overrideWith((ref) => ['Hanako']),
        ],
        child: MaterialApp(
          locale: const Locale('ja'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const Scaffold(body: Row(children: [BuyerNameFilterChip()])),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lets an adult choose a buyer', (tester) async {
    await pumpChip(tester, AgeGroup.adult);

    await tester.tap(find.byType(InputChip));
    await tester.pumpAndSettle();

    expect(find.text('Hanako'), findsOne);
  });

  // 購入者名の履歴は子どもには読めない
  testWidgets('does not offer buyers to a child', (tester) async {
    await pumpChip(tester, AgeGroup.child);

    expect(find.byType(InputChip), findsNothing);
  });
}
