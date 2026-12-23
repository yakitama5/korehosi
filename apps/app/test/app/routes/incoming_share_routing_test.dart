import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/item_edit_page.dart';
import 'package:flutter_app/app/routes/importer.dart';
import 'package:flutter_app/app/routes/src/providers/pending_route_provider.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/share.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/notification.dart';

import '../../test_utils/src/incoming_share_app.dart';

const _url = 'https://example.com/a';
const _noUrl = '共有された内容にURLがありません';
const _editing = '編集を終えると共有したURLを開きます';

void main() {
  setUp(() => LocaleSettings.setLocaleRaw('ja'));

  testWidgets('starts at the item list without a share', (tester) async {
    final app = await ShareApp.start(tester);

    expect(app.location, '/items');
    expect(find.byType(ItemEditPage), findsNothing);
    expect(app.currentGroupId, isNull);
  });

  testWidgets('opens the form after sign-in and registration', (tester) async {
    final app = await ShareApp.start(
      tester,
      signedIn: false,
      registered: false,
      shared: [_url],
    );
    expect(app.location, '/start');
    expect(app.receiver.entries, isEmpty);

    await app.signIn();
    expect(app.location, '/onboard_form');
    await app.register();

    expect(app.location, '/items/edit');
    expect(app.currentGroupId, GroupId('group0'));
    expect(app.shares.draft?.url, Uri.parse(_url));
    expect(app.shares.pending, isNull);
  });

  testWidgets('opens a share received while running', (tester) async {
    final app = await ShareApp.start(tester);

    await app.share('これ $_url');

    expect(app.location, '/items/edit');
  });

  testWidgets('tells that the content has no URL once', (tester) async {
    final app = await ShareApp.start(
      tester,
      signedIn: false,
      shared: ['欲しい物', 'https://'],
    );

    expect(find.text(_noUrl), findsOneWidget);
    expect(app.location, '/start');
    expect(app.receiver.entries, isEmpty);
  });

  testWidgets('selects a group when there are two', (tester) async {
    final app = await ShareApp.start(
      tester,
      groupNames: ['家族', '友達'],
      shared: [_url],
    );
    expect(find.text('追加するグループを選択'), findsOneWidget);
    expect(app.location, '/items');

    await app.tap('友達');

    expect(app.currentGroupId, GroupId('group1'));
    expect(app.location, '/items/edit');
  });

  testWidgets('keeps the share when the selection is closed', (tester) async {
    final app = await ShareApp.start(
      tester,
      groupNames: ['家族', '友達'],
      shared: [_url],
    );
    await app.tap('キャンセル');
    await app.tap('あとで続ける');

    expect(app.location, '/items');
    expect(app.shares.pending?.url, Uri.parse(_url));
    expect(find.text('追加するグループを選択'), findsNothing);
    await app.router.go('/settings');
    expect(find.text('追加するグループを選択'), findsNothing);

    await app.resume();
    expect(find.text('追加するグループを選択'), findsOneWidget);
    await app.tap('キャンセル');
    await app.tap('あとで続ける');
  });

  testWidgets('discards the share from the selection', (tester) async {
    final app = await ShareApp.start(
      tester,
      groupNames: ['家族', '友達'],
      shared: [_url],
    );
    await app.tap('キャンセル');
    await app.tap('破棄');

    expect(app.shares.pending, isNull);
    await app.resume();
    expect(find.text('追加するグループを選択'), findsNothing);
  });

  testWidgets('keeps the share without a group', (tester) async {
    final app = await ShareApp.start(tester, groupNames: [], shared: [_url]);
    expect(find.text('グループが選択されていません'), findsOneWidget);
    await app.tap('OK');

    await app.resume();

    expect(find.text('グループが選択されていません'), findsNothing);
    expect(app.location, '/items');
    expect(app.shares.pending, isNotNull);
  });

  testWidgets('processes the invite first', (tester) async {
    final app = await ShareApp.start(
      tester,
      signedIn: false,
      registered: false,
      shared: [_url],
    );
    app.links.add(Uri.parse('https://example.com/share_link/invite-a'));
    await app.settle();
    await app.signIn();
    await app.register();

    expect(app.joinedInvites, ['invite-a']);
    expect(app.container.read(pendingRouteProvider), isNull);
    expect(app.location, '/share_link/:shareLinkId');
    expect(app.shares.pending, isNotNull);

    await app.router.go('/items');
    expect(app.location, '/items/edit');
  });

  testWidgets('waits while another input is open', (tester) async {
    final app = await ShareApp.start(tester);
    await app.router.go('/settings/profile');

    await app.share(_url);

    expect(app.location, '/settings/profile');
    expect(find.text(_editing), findsOneWidget);

    await app.router.back();
    expect(app.location, '/items/edit');
  });

  for (final (label, location, discarded) in [
    ('再開', '/items/edit', false),
    ('閉じる', '/items', false),
    ('破棄', '/items', true),
  ]) {
    testWidgets('asks to resume a held draft: $label', (tester) async {
      final app = await ShareApp.start(
        tester,
        prepare: (app) => app.store.state = IncomingShareState(
          draft: IncomingShare(
            id: IncomingShareId('held'),
            receivedAt: app.now,
            source: IncomingShareSource.androidSend,
            url: Uri.parse('https://shop.example.com/secret'),
          ),
        ),
      );
      expect(find.text('前に共有したURLが残っています'), findsOneWidget);
      expect(find.text('shop.example.com'), findsOneWidget);
      expect(find.textContaining('secret'), findsNothing);

      await app.tap(label);

      expect(app.location, location);
      expect(app.shares.draft == null, discarded);
      if (label == '閉じる') {
        await app.router.go('/settings');
        expect(find.text('前に共有したURLが残っています'), findsNothing);
        await app.resume();
        expect(find.text('前に共有したURLが残っています'), findsOneWidget);
      }
    });
  }

  testWidgets('opens a share received while asking to resume', (tester) async {
    final app = await ShareApp.start(
      tester,
      prepare: (app) => app.store.state = IncomingShareState(
        draft: IncomingShare(
          id: IncomingShareId('held'),
          receivedAt: app.now,
          source: IncomingShareSource.androidSend,
          url: Uri.parse(_url),
        ),
      ),
    );

    await app.share('$_url/next');
    expect(app.location, '/items');
    await app.tap('閉じる');

    expect(app.location, '/items/edit');
    expect(app.shares.draft?.url, Uri.parse('$_url/next'));
  });

  testWidgets('does not ask again after returning while asking', (
    tester,
  ) async {
    final app = await ShareApp.start(
      tester,
      prepare: (app) => app.store.state = IncomingShareState(
        draft: IncomingShare(
          id: IncomingShareId('held'),
          receivedAt: app.now,
          source: IncomingShareSource.androidSend,
          url: Uri.parse(_url),
        ),
      ),
    );

    await app.resume();
    await app.tap('閉じる');

    expect(find.text('前に共有したURLが残っています'), findsNothing);
  });

  testWidgets('opens a share received during the selection', (tester) async {
    final app = await ShareApp.start(
      tester,
      groupNames: ['家族', '友達'],
      shared: [_url],
    );

    await app.share('$_url/next');
    await app.tap('キャンセル');
    await app.tap('破棄');

    expect(find.text('追加するグループを選択'), findsOneWidget);
    await app.tap('友達');
    expect(app.location, '/items/edit');
    expect(app.shares.draft?.url, Uri.parse('$_url/next'));
  });

  for (final (name, nextUser) in [
    ('the same account', 'member'),
    ('another account', 'other'),
  ]) {
    testWidgets('drops shares when auth is lost: $name', (tester) async {
      final app = await ShareApp.start(tester, shared: [_url]);
      expect(app.shares.draft, isNotNull);

      await app.expireAuth();
      expect(app.shares, const IncomingShareState());
      await app.signIn(userId: nextUser);
      await app.register();

      expect(find.text('前に共有したURLが残っています'), findsNothing);
    });
  }

  testWidgets('drops shares when the account is switched', (tester) async {
    final app = await ShareApp.start(
      tester,
      groupNames: ['家族', '友達'],
      shared: [_url],
    );
    await app.tap('キャンセル');
    await app.tap('あとで続ける');
    expect(app.shares.pending, isNotNull);

    await app.signIn(userId: 'other');

    expect(app.shares, const IncomingShareState());
  });

  testWidgets('keeps the share when a notification moves away', (tester) async {
    final app = await ShareApp.start(tester, shared: [_url]);
    expect(app.location, '/items/edit');

    app.notifications.add(const NotificationMessage(path: '/items'));
    await app.settle();

    expect(app.location, '/items');
    expect(app.shares.draft?.url, Uri.parse(_url));
  });

  testWidgets('keeps the share when launched with a notification', (
    tester,
  ) async {
    final app = await ShareApp.start(
      tester,
      shared: [_url],
      prepare: (app) => app.initialNotification = const NotificationMessage(
        path: '/settings/groups',
      ),
    );

    expect(app.location, '/items/edit');
    expect(app.shares.draft?.url, Uri.parse(_url));
  });

  group('form', () {
    Finder field(String label) => find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          (widget.decoration?.labelText?.startsWith(label) ?? false),
    );

    String? textOf(WidgetTester tester, String label) =>
        tester.widget<TextField>(field(label)).controller?.text;

    Future<void> save(ShareApp app) async {
      await app.tester.tap(find.byType(SaveButton));
      await app.settle();
    }

    testWidgets('sets the URL and saves the edited values', (tester) async {
      final app = await ShareApp.start(tester, shared: [_url]);
      expect(textOf(tester, 'URL'), _url);

      await tester.enterText(field('ほしいものの名前'), '積み木');
      await tester.enterText(field('ほしい人'), 'たろう');
      await tester.enterText(field('メモ'), '青いもの');
      await tester.enterText(field('URL'), '$_url/edited');
      await save(app);

      final added = app.items.added.single;
      expect(added[#name], '積み木');
      expect(added[#wanterName], 'たろう');
      expect(added[#memo], '青いもの');
      expect(added[#urls], ['$_url/edited']);
      expect(app.location, '/items');
      expect(app.shares.draft, isNull);
      expect(app.shares.pending, isNull);
    });

    testWidgets('keeps the draft when saving fails', (tester) async {
      final app = await ShareApp.start(tester, shared: [_url]);
      app.items.failAdd = true;

      await tester.enterText(field('ほしいものの名前'), '積み木');
      await save(app);

      expect(app.location, '/items/edit');
      expect(app.shares.draft?.url, Uri.parse(_url));
    });

    testWidgets('saves after the draft has expired while shown', (
      tester,
    ) async {
      final app = await ShareApp.start(tester, shared: [_url]);
      app.now = app.now.add(const Duration(hours: 25));
      await app.resume();
      expect(app.shares.draft, isNull);
      expect(textOf(tester, 'URL'), _url);

      await tester.enterText(field('ほしいものの名前'), '積み木');
      await save(app);

      expect(app.items.added.single[#urls], [_url]);
      expect(app.location, '/items');
    });

    for (final (label, location, kept) in [
      ('あとで続ける', '/items', true),
      ('破棄', '/items', false),
      ('編集に戻る', '/items/edit', true),
    ]) {
      testWidgets('asks before closing an unedited form: $label', (
        tester,
      ) async {
        final app = await ShareApp.start(tester, shared: [_url]);
        await app.router.back();
        expect(find.text('共有したURLをどうしますか？'), findsOneWidget);

        await app.tap(label);

        expect(app.location, location);
        expect(app.shares.draft != null, kept);
        expect(find.text('前に共有したURLが残っています'), findsNothing);
      });
    }

    testWidgets('opens the waiting share after closing', (tester) async {
      final app = await ShareApp.start(tester, shared: [_url]);
      await app.share('$_url/next');
      expect(find.text(_editing), findsOneWidget);
      expect(textOf(tester, 'URL'), _url);

      await tester.enterText(field('ほしいものの名前'), '積み木');
      await save(app);

      expect(app.location, '/items/edit');
      expect(textOf(tester, 'URL'), '$_url/next');
      expect(textOf(tester, 'ほしいものの名前'), isEmpty);
    });

    testWidgets('keeps the draft when leaving by another route', (
      tester,
    ) async {
      final app = await ShareApp.start(tester, shared: [_url]);

      await app.router.go('/items');

      expect(app.shares.draft?.url, Uri.parse(_url));
      expect(app.container.read(shownIncomingShareProvider), isNull);
      await app.resume();
      expect(find.text('前に共有したURLが残っています'), findsOneWidget);
    });

    testWidgets('opens an empty form for a removed share', (tester) async {
      final app = await ShareApp.start(tester);

      app.container
          .read(goRouterProvider)
          .go('/items/edit', extra: 'missing');
      await app.settle();

      expect(find.text('共有の期限が切れました'), findsOneWidget);
      expect(textOf(tester, 'URL'), isEmpty);
      await app.router.back();
      expect(app.location, '/items');
    });

    testWidgets('closes the normal form without asking', (tester) async {
      final app = await ShareApp.start(tester);
      await app.router.go('/items/edit');

      await app.router.back();

      expect(app.location, '/items');
    });
  });
}
