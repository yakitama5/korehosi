import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/items_wanter_chip.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart'
    show CurrentGroupId, currentGroupIdProvider;
import 'package:packages_application/item.dart';
import 'package:packages_designsystem/i18n.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/group.dart' show GroupId;

void main() {
  const title = 'ほしい人';

  Future<ProviderContainer> pumpChip(
    WidgetTester tester, {
    List<String> names = const ['Hanako', '  '],
    bool fails = false,
  }) async {
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        currentGroupIdProvider.overrideWith(_FakeCurrentGroupId.new),
        wanterNameSuggestionProvider.overrideWith((ref) {
          if (fails) {
            throw Exception('failed to load');
          }
          return names;
        }),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ja'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          scaffoldMessengerKey: SnackBarManager.rootScaffoldMessengerKey,
          // 一覧と同じく横スクロールの中に置く
          home: const Scaffold(
            body: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ItemsWanterChip(),
            ),
          ),
        ),
      ),
    );
    return container;
  }

  // 固定の選択肢は先頭側、候補の名前は末尾側に並ぶ
  Future<void> choose(
    WidgetTester tester,
    String option, {
    bool name = false,
  }) async {
    await tester.tap(find.byType(InputChip));
    await tester.pumpAndSettle();
    final finder = find.descendant(
      of: find.byType(Dialog),
      matching: find.text(option),
    );
    await tester.tap(name ? finder.last : finder.first);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  (String?, bool) wanter(ProviderContainer container) {
    final query = container.read(itemsSearchQueryProvider);
    return (query.wanterName, query.onlyUnsetWanter);
  }

  bool selected(WidgetTester tester) =>
      tester.widget<InputChip>(find.byType(InputChip)).selected;

  testWidgets('selects a name, unset and all', (tester) async {
    final container = await pumpChip(tester);
    expect(find.text(title), findsOne);
    expect(selected(tester), isFalse);

    await choose(tester, 'Hanako');
    expect(wanter(container), ('Hanako', false));
    expect(find.text('ほしい人: Hanako'), findsOne);
    expect(selected(tester), isTrue);

    await choose(tester, commonI18n.common.all);
    expect(wanter(container), (null, false));
    expect(selected(tester), isFalse);
  });

  testWidgets('distinguishes names from the fixed choices', (tester) async {
    final unset = commonI18n.common.unset;
    final container = await pumpChip(tester, names: ['all', unset]);

    await choose(tester, 'all', name: true);
    expect(wanter(container), ('all', false));

    await choose(tester, unset, name: true);
    expect(wanter(container), (unset, false));

    await choose(tester, unset);
    expect(wanter(container), (null, true));
    expect(find.text('ほしい人: <未設定>'), findsOne);
    expect(selected(tester), isTrue);
  });

  testWidgets('merges names that differ only in the space', (tester) async {
    await pumpChip(tester, names: ['山田　太郎', '山田 太郎']);

    await tester.tap(find.byType(InputChip));
    await tester.pumpAndSettle();

    expect(find.textContaining('山田'), findsOne);
  });

  testWidgets('keeps the condition when cancelled', (tester) async {
    final container = await pumpChip(tester);
    await choose(tester, 'Hanako');

    await tester.tap(find.byType(InputChip));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text(commonI18n.common.all),
      ),
    );
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(wanter(container), ('Hanako', false));
  });

  testWidgets('shortens a long name and keeps a removed one', (tester) async {
    final name = 'とても長い名前' * 10;
    final container = await pumpChip(tester, names: const []);
    container.read(itemsSearchQueryProvider.notifier).changeWanterName(name);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(InputChip)).width, lessThan(280));

    await tester.tap(find.byType(InputChip));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: find.byType(Dialog), matching: find.text(name)),
      findsOne,
    );
  });

  testWidgets('tells that the candidates could not be loaded', (tester) async {
    await pumpChip(tester, fails: true);

    await tester.tap(find.byType(InputChip));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(SnackBar), findsOne);
  });
}

class _FakeCurrentGroupId extends CurrentGroupId {
  @override
  GroupId? build() => GroupId('group');
}
