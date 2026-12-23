import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/items_view.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart' show currentGroupProvider;
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';

final _reload = NotifierProvider<_Reload, int>(_Reload.new);

class _Reload extends Notifier<int> {
  @override
  int build() => 0;

  void reload() => state++;
}

void main() {
  testWidgets('allows a later page to arrive before the first page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 6000);
    addTearDown(tester.view.reset);
    final firstPage = Completer<PageInfo<Item>>();
    final container = ProviderContainer(
      overrides: [
        searchItemsProvider.overrideWith((ref, page) {
          if (ref.watch(_reload) == 0) {
            return _page(page, totalCount: 20);
          }
          // 再読込では1ページ目が遅れて届き、件数が減る
          return page == 1 ? firstPage.future : _page(page, totalCount: 12);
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
            body: CustomScrollView(
              slivers: [ItemsView(viewLayout: ViewLayout.list)],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    container.read(_reload.notifier).reload();
    // 読込中の表示はアニメーションを続けるため、時間だけ進める
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(tester.takeException(), isNull);
    expect(find.text('name-11'), findsOne);
    expect(find.text('name-12'), findsNothing);

    firstPage.complete(_page(1, totalCount: 12));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}

PageInfo<Item> _page(int page, {required int totalCount}) => PageInfo(
  items: [
    for (var i = (page - 1) * 10; i < totalCount && i < page * 10; i++)
      Item(
        id: ItemId('$i'),
        name: 'name-$i',
        wishRank: 1,
        purchaseStatus: PurchaseStatus.notPurchased,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
  ],
  totalCount: totalCount,
);
