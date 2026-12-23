import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/items_chips.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart'
    show CurrentGroupId, currentGroupIdProvider;
import 'package:packages_application/item.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart' show GroupId;
import 'package:packages_domain/item.dart';

void main() {
  testWidgets('clears the filters and keeps the order and layout', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        currentGroupIdProvider.overrideWith(_FakeCurrentGroupId.new),
        itemsViewLayoutProvider.overrideWithValue(ViewLayout.grid),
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
          home: const Scaffold(
            body: CustomScrollView(slivers: [ItemsChips()]),
          ),
        ),
      ),
    );
    final clear = find.byIcon(Icons.filter_alt_off);
    expect(clear, findsNothing);

    const order = ItemsOrder(key: ItemOrderKey.name, sortOrder: SortOrder.asc);
    container.read(itemsSearchQueryProvider.notifier)
      ..changeItemsOrder(order)
      ..changePurchaseStatus([PurchaseStatus.purchased]);
    await tester.pump();
    expect(find.text('すべて解除 (1)'), findsOne);

    container.read(itemsSearchQueryProvider.notifier)
      ..changeMinimumWishRank(0)
      ..changeWanterName('Hanako');
    await tester.pump();
    expect(find.text('すべて解除 (3)'), findsOne);
    expect(find.byTooltip('適用中の条件3件をすべて解除'), findsOne);

    await tester.tap(clear);
    await tester.pumpAndSettle();

    expect(
      container.read(itemsSearchQueryProvider),
      ItemsSearchQuery.initial.copyWith(itemsOrder: order),
    );
    expect(container.read(itemsViewLayoutProvider), ViewLayout.grid);
    expect(clear, findsNothing);
  });
}

class _FakeCurrentGroupId extends CurrentGroupId {
  @override
  GroupId? build() => GroupId('group');
}
