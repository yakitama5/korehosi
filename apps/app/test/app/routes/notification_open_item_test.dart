import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/src/background_notification_click_listener.dart';
import 'package:flutter_app/app/routes/src/providers/go_router_provider.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/common.dart';
import 'package:packages_application/group.dart'
    show currentGroupProvider, joinGroupsProvider;
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/notification.dart';
import 'package:packages_domain/user.dart';

/// 実際のルート定義で、通知を押した時の遷移を確認する
void main() {
  late _Session session;
  late StreamController<NotificationMessage> messages;
  setUp(() {
    session = _Session();
    messages = StreamController<NotificationMessage>();
  });
  tearDown(() => messages.close());

  Future<void> pump(
    WidgetTester tester, {
    required _Store store,
    NotificationMessage? initialMessage,
  }) async {
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          initialLocationProvider.overrideWithValue('/items'),
          authStatusProvider.overrideWith(
            (ref) => Stream.value(
              AuthStatus(
                userId: UserId('me'),
                isAnonymous: false,
                linkedGoogle: true,
                linkedApple: false,
              ),
            ),
          ),
          authUserProvider.overrideWith((ref) => _user),
          userSessionRepositoryProvider.overrideWithValue(session),
          currentGroupProvider.overrideWith((ref) => null),
          joinGroupsProvider.overrideWith((ref) => null),
          itemRepositoryProvider.overrideWithValue(store),
          notificationMessageProvider.overrideWith((ref) => messages.stream),
          // 実際と同じく、起動後に非同期で取得できる
          initialNotificationMessageProvider.overrideWith((ref) async {
            await Future<void>.delayed(const Duration(milliseconds: 10));
            return initialMessage;
          }),
        ],
        child: Consumer(
          builder: (_, ref, _) {
            ref.watch(loadingProvider);
            return MaterialApp.router(
              routerConfig: ref.watch(goRouterProvider),
              locale: const Locale('ja'),
              supportedLocales: AppLocaleUtils.supportedLocales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (_, child) => ResponsiveAutoScaleBox(
                child: BackgroundNotificationClickListener(child: child),
              ),
            );
          },
        ),
      ),
    );
    await _settle(tester);
  }

  // 実際の通知は、1件ごとにmessageIdが異なる
  var count = 0;
  NotificationMessage toGroupB() => NotificationMessage(
    messageId: NotificationMessageId('message-${count++}'),
    groupId: GroupId('b'),
    path: '/items/item/item-b',
  );

  testWidgets('opens the item of another group on launch', (tester) async {
    final store = _Store();
    await pump(tester, store: store, initialMessage: toGroupB());

    expect(session.groupId, GroupId('b'));
    expect(find.widgetWithText(AppBar, 'bicycle'), findsOne);
  });

  testWidgets('opens the item of another group while running', (tester) async {
    final store = _Store();
    await pump(tester, store: store);

    messages.add(toGroupB());
    await _settle(tester);

    expect(session.groupId, GroupId('b'));
    expect(find.widgetWithText(AppBar, 'bicycle'), findsOne);
  });

  // グループ指定がない通知は、選び直しがないため再取得の指示が必要
  for (final withGroup in [true, false]) {
    testWidgets('shows the latest status of the displayed item '
        '(with group: $withGroup)', (tester) async {
      final store = _Store();
      await pump(tester, store: store);
      messages.add(toGroupB());
      await _settle(tester);
      expect(find.text('old memo'), findsOne);

      store.memo = 'new memo';
      final next = toGroupB();
      messages.add(withGroup ? next : next.copyWith(groupId: null));
      await _settle(tester);

      expect(find.text('new memo'), findsOne);
      expect(find.text('old memo'), findsNothing);
    });
  }
}

/// 読み込みを待つため、描画の予定がない間も時間を進める
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

class _Session extends Fake implements UserSessionRepository {
  GroupId groupId = GroupId('a');

  @override
  GroupId? fetchCurrentGroupId() => groupId;

  @override
  Future<void> setCurrentGroupId({required GroupId groupId}) async =>
      this.groupId = groupId;

  @override
  ViewLayout? fetchItemsPageViewLayout() => ViewLayout.list;
}

final _user = User(
  id: UserId('me'),
  name: 'Me',
  joinGroupIds: [GroupId('a'), GroupId('b')],
  ageGroup: AgeGroup.adult,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _Store extends Fake implements ItemRepository {
  String memo = 'old memo';

  Item get _item => Item(
    id: ItemId('item-b'),
    name: 'bicycle',
    memo: memo,
    wishRank: 1,
    purchaseStatus: PurchaseStatus.notPurchased,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  @override
  Future<Item?> fetchByGroupIdAndItemId({
    required GroupId groupId,
    required ItemId itemId,
    required AgeGroup ageGroup,
  }) async => groupId == GroupId('b') ? _item : null;

  @override
  Future<PageInfo<Item>> searchItems({
    ItemsCursor? cursor,
    required int pageSize,
    required GroupId groupId,
    required AgeGroup ageGroup,
    required ItemsSearchQuery query,
  }) async => PageInfo.empty();
}
