import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/items_view.dart';
import 'package:flutter_app/app/pages/item/item_page.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart'
    show
        CurrentGroupId,
        currentGroupIdProvider,
        currentGroupProvider,
        joinGroupsProvider;
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/i18n.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart' show Group, GroupId;
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';

/// 他の大人が予約した欲しい物の、一覧と詳細の見え方
void main() {
  const plan = PurchaseStatus.purchasePlan;
  const done = PurchaseStatus.purchased;
  const hidden = PurchaseStatus.notPurchased;
  final sentAt = DateTime(2026, 2);
  final cases = <(AgeGroup, bool, DateTime?, PurchaseStatus)>[
    (AgeGroup.adult, true, null, plan),
    (AgeGroup.adult, false, null, plan),
    (AgeGroup.adult, true, sentAt, done),
    (AgeGroup.adult, false, sentAt, done),
    // サプライズの予定は、子どもには未購入に見える
    (AgeGroup.child, true, null, hidden),
    (AgeGroup.child, false, null, plan),
    (AgeGroup.child, true, sentAt, done),
    (AgeGroup.child, false, sentAt, done),
  ];

  Future<void> pump(
    WidgetTester tester, {
    required AgeGroup ageGroup,
    required bool surprise,
    required DateTime? sentAt,
    required Widget page,
  }) async {
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);
    final purchase = Purchase(
      id: PurchaseId('item'),
      surprise: surprise,
      sentAt: sentAt,
      buyerName: 'secret-buyer',
      memo: 'secret-memo',
      price: 98765,
      uid: 'other',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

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
          currentGroupIdProvider.overrideWith(_CurrentGroupId.new),
          currentGroupProvider.overrideWith((ref) => _group),
          joinGroupsProvider.overrideWith((ref) => null),
          itemRepositoryProvider.overrideWithValue(_Store(purchase)),
        ],
        child: MaterialApp(
          locale: const Locale('ja'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: ResponsiveAutoScaleBox(child: page),
        ),
      ),
    );
    // 読み込み表示は止まらないため、時間を決めて進める
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  void expectStatus(AgeGroup ageGroup, PurchaseStatus status) {
    final isAdult = ageGroup == AgeGroup.adult;
    for (final value in PurchaseStatus.values) {
      expect(
        find.text(commonI18n.kEnum.purchaseStatus(context: value)),
        value == status ? findsOne : findsNothing,
      );
    }
    // 他の人の予約がある欲しい物は、誰も予約できない。子どもには常に出さない
    if (!isAdult || status != PurchaseStatus.notPurchased) {
      expect(find.byIcon(Icons.add_shopping_cart), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
    }
  }

  for (final (ageGroup, surprise, sentAt, status) in cases) {
    final name = '${ageGroup.name} surprise: $surprise sent: ${sentAt != null}';

    for (final layout in ViewLayout.values) {
      testWidgets('${layout.name} of the list: $name', (tester) async {
        await pump(
          tester,
          ageGroup: ageGroup,
          surprise: surprise,
          sentAt: sentAt,
          page: Scaffold(
            body: CustomScrollView(slivers: [ItemsView(viewLayout: layout)]),
          ),
        );

        expect(find.text('bicycle'), findsOne);
        expectStatus(ageGroup, status);
        expect(find.textContaining('secret-'), findsNothing);
      });
    }

    testWidgets('detail: $name', (tester) async {
      await pump(
        tester,
        ageGroup: ageGroup,
        surprise: surprise,
        sentAt: sentAt,
        page: ProviderScope(
          overrides: [
            ItemDetailProviders.itemIdProvider.overrideWithValue(
              ItemId('item'),
            ),
          ],
          child: const ItemPage(),
        ),
      );

      expectStatus(ageGroup, status);
      final visible = ageGroup == AgeGroup.adult ? findsOne : findsNothing;
      expect(find.text('secret-buyer'), visible);
      expect(find.text('secret-memo'), visible);
      expect(find.textContaining('98,765'), visible);
    });
  }
}

final _group = Group(
  id: GroupId('family'),
  name: 'family',
  joinUids: [UserId('me'), UserId('other')],
  ownerUid: UserId('other'),
  premium: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _CurrentGroupId extends CurrentGroupId {
  @override
  GroupId build() => GroupId('family');
}

/// `FirebaseItemRepository`と同じく、子どもには購入情報を渡さない
class _Store extends Fake implements ItemRepository {
  _Store(this.purchase);

  final Purchase purchase;

  Item _item(AgeGroup ageGroup) => Item(
    id: ItemId('item'),
    name: 'bicycle',
    wishRank: 1,
    purchase: ageGroup == AgeGroup.adult ? purchase : null,
    purchaseStatus: purchase.status(ageGroup),
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  @override
  Future<Item?> fetchByGroupIdAndItemId({
    required GroupId groupId,
    required ItemId itemId,
    required AgeGroup ageGroup,
  }) async => _item(ageGroup);

  @override
  Future<PageInfo<Item>> searchItems({
    ItemsCursor? cursor,
    required int pageSize,
    required GroupId groupId,
    required AgeGroup ageGroup,
    required ItemsSearchQuery query,
  }) async => PageInfo(items: [_item(ageGroup)], totalCount: 1);
}
