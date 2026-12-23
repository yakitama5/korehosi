import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/group/share_link_page.dart';
import 'package:flutter_app/app/routes/importer.dart';
import 'package:flutter_app/app/routes/src/dynamic_link_listener.dart';
import 'package:flutter_app/app/routes/src/providers/pending_route_provider.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:nested/nested.dart';
import 'package:packages_application/common.dart';
import 'package:packages_application/group.dart';
import 'package:packages_application/i18n.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/i18n.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/user.dart';

import '../../test_utils/src/recording_analytics_service.dart';

const _invite = '/share_link/invite-a';

void main() {
  setUp(() => LocaleSettings.setLocaleRaw('ja'));

  // 招待を開くときの状態と、サーバーの応答ごとの最終画面
  const users = ['signed out', 'unregistered', 'registered'];
  const outcomes = <(String, JoinGroupErrorCode?, String, String)>[
    ('valid', null, '/settings/groups', '参加中のグループ'),
    (
      'expired',
      JoinGroupErrorCode.invalidDate,
      _invite,
      '招待リンクの有効期限が切れています',
    ),
    ('joined', JoinGroupErrorCode.joinedGroup, _invite, 'すでに参加しています'),
    ('limit over', JoinGroupErrorCode.overCount, _invite, '参加できるグループの上限です'),
    (
      'unknown id',
      JoinGroupErrorCode.invalidRequest,
      _invite,
      '招待リンクが正しくありません',
    ),
  ];

  for (final cold in [true, false]) {
    for (final user in users) {
      for (final (name, code, location, text) in outcomes) {
        final timing = cold ? 'cold' : 'warm';
        testWidgets('$timing start, $user, $name invite', (tester) async {
          final app = await _App.start(
            tester,
            cold: cold,
            signedIn: user != 'signed out',
            registered: user == 'registered',
          );
          app.repository.results['invite-a'] = Future.syncValue(code);
          await app.open(_invite);

          if (user == 'signed out') {
            expect(app.location, '/start');
            expect(app.repository.joined, isEmpty);
            await app.signIn();
          }
          if (user != 'registered') {
            expect(app.location, '/onboard_form');
            expect(app.repository.joined, isEmpty);
            await app.register();
          }

          expect(app.location, location);
          expect(find.text(text), findsOneWidget);
          expect(app.repository.joined, ['invite-a']);
          expect(app.pending, isNull);
          // 認証・登録をはさんでも、開いた数と参加要求は1回ずつ
          expect(app.analytics.log, [
            'invite_opened {}',
            startsWith('invite_join_result'),
          ]);
        });
      }
    }
  }

  for (final cold in [true, false]) {
    final timing = cold ? 'cold' : 'warm';
    testWidgets('$timing start ignores a malformed invite ID', (tester) async {
      final app = await _App.start(
        tester,
        cold: cold,
        signedIn: true,
        registered: true,
      );
      await app.open('/share_link/not.valid');
      if (cold) {
        await app.restore();
      }

      expect(app.location, '/items');
      expect(app.repository.joined, isEmpty);
      expect(app.pending, isNull);
    });
  }

  testWidgets('opens the joined group from the result', (tester) async {
    final app = await _App.start(tester, signedIn: true, registered: true);
    app.repository
      ..results['invite-a'] = Future.syncValue(JoinGroupErrorCode.joinedGroup)
      ..linkGroupId = GroupId('group');
    app.emitUser(registered: true, joinGroupIds: [GroupId('group')]);
    await app.settle();
    await app.open(_invite);

    await tester.tap(find.text('このグループを開く'));
    await app.settle();

    expect(app.location, '/settings/groups/group/group');
  });

  testWidgets('keeps the invite when auth and user notify together', (
    tester,
  ) async {
    final app = await _App.start(tester);
    await app.open(_invite);

    app
      ..emitAuth(signedIn: true)
      ..emitUser(registered: true);
    await app.settle();

    expect(app.repository.joined, ['invite-a']);
  });

  testWidgets('keeps the invite when the user updates while opening', (
    tester,
  ) async {
    final app = await _App.start(tester, signedIn: true, registered: true);

    app.links.add(Uri.parse('https://example.com$_invite'));
    await tester.idle();
    app.emitUser(registered: true, name: 'renamed');
    await app.settle();

    expect(app.repository.joined, ['invite-a']);
  });

  testWidgets('does not join before authentication on a direct URL', (
    tester,
  ) async {
    final app = await _App.start(tester, initialLocation: _invite);

    expect(app.repository.joined, isEmpty);
    expect(app.location, '/start');
  });

  testWidgets('returns to the invite only once', (tester) async {
    final app = await _App.start(tester);
    await app.open(_invite);
    await app.signIn();
    await app.register();
    expect(app.repository.joined, ['invite-a']);

    app.emitAuth(signedIn: false);
    await app.settle();
    await app.signIn();
    await app.register();

    expect(app.location, '/items');
    expect(app.repository.joined, ['invite-a']);
  });

  for (final (name, nextUser) in [
    ('signing out', null),
    ('switching the account', 'other'),
  ]) {
    testWidgets('drops a leftover invite on $name', (tester) async {
      final app = await _App.start(tester, signedIn: true, registered: true);
      // 招待の画面に着く前に別の画面へ移り、保持だけが残る
      app.links.add(Uri.parse('https://example.com$_invite'));
      await tester.idle();
      app.container.read(goRouterProvider).go('/settings');
      await app.settle();
      expect(app.pending, _invite);
      expect(app.repository.joined, isEmpty);

      app.emitAuth(signedIn: nextUser != null, userId: nextUser ?? 'member');
      await app.settle();
      expect(app.pending, isNull);

      if (nextUser == null) {
        app.emitAuth(signedIn: true, userId: 'other');
        await app.settle();
        await app.register();
      }
      expect(app.repository.joined, isEmpty);
    });
  }

  testWidgets('does not hold a processed invite again on sign-out', (
    tester,
  ) async {
    final app = await _App.start(tester, signedIn: true, registered: true);
    app.repository.results['invite-a'] = Future.syncValue(
      JoinGroupErrorCode.invalidDate,
    );
    await app.open(_invite);

    app.emitAuth(signedIn: false);
    await app.settle();
    expect(app.location, '/start');
    expect(app.pending, isNull);
    await app.signIn();
    await app.register();
    expect(app.location, '/items');
    expect(app.repository.joined, ['invite-a']);

    // 同じリンクを改めて開いた場合は保持する
    app.emitAuth(signedIn: false);
    await app.settle();
    await app.open(_invite);
    expect(app.pending, _invite);
    await app.signIn();
    await app.register();
    expect(app.repository.joined, ['invite-a', 'invite-a']);
  });

  testWidgets('forgets the invite when cancelled', (tester) async {
    final app = await _App.start(tester);
    await app.open(_invite);

    await tester.tap(find.text('キャンセル'));
    await app.settle();
    expect(find.text('キャンセル'), findsNothing);
    await app.signIn();
    await app.register();

    expect(app.location, '/items');
    expect(app.repository.joined, isEmpty);
  });

  testWidgets('shows the pending invite to an unregistered user', (
    tester,
  ) async {
    final app = await _App.start(tester, signedIn: true);
    await app.open(_invite);

    expect(find.text('キャンセル'), findsOneWidget);
  });

  testWidgets('shows no banner without an invite', (tester) async {
    await _App.start(tester);

    expect(find.text('キャンセル'), findsNothing);
  });

  testWidgets('ignores links other than invites', (tester) async {
    final app = await _App.start(
      tester,
      signedIn: true,
      registered: true,
    );
    await app.open('/settings/account');

    expect(app.location, '/items');
  });

  testWidgets('moves to the items after joining', (tester) async {
    final app = await _App.start(tester, signedIn: true, registered: true);
    app.repository.results['invite-a'] = Future.syncValue(null);
    await app.open(_invite);
    expect(app.location, '/settings/groups');

    app.container.read(goRouterProvider).go('/items');
    await app.settle();

    expect(app.location, '/items');
    expect(tester.takeException(), isNull);

    // 両方の追加ボタンが組み立てられた状態で、画面全体が切り替わる
    app.repository.results['invite-b'] = Future.syncValue(null);
    await app.open('/share_link/invite-b');

    expect(app.location, '/settings/groups');
    expect(tester.takeException(), isNull);
  });

  testWidgets('processes a link while it is shown only once', (tester) async {
    final app = await _App.start(
      tester,
      signedIn: true,
      registered: true,
    );
    final completer = Completer<JoinGroupErrorCode?>();
    app.repository.results['invite-a'] = completer.future;
    await app.open(_invite, settle: false);
    await app.open(_invite, settle: false);
    completer.complete(JoinGroupErrorCode.invalidDate);
    await app.settle();

    expect(app.repository.joined, ['invite-a']);
  });

  testWidgets('processes the same link again after it has finished', (
    tester,
  ) async {
    final app = await _App.start(tester, signedIn: true, registered: true);
    app.repository.results['invite-a'] = Future.syncValue(
      JoinGroupErrorCode.joinedGroup,
    );
    await app.open(_invite);
    app.repository.results['invite-a'] = Future.syncValue(
      JoinGroupErrorCode.invalidDate,
    );
    await app.open(_invite);

    expect(app.repository.joined, ['invite-a', 'invite-a']);
    expect(find.text('招待リンクの有効期限が切れています'), findsOneWidget);
    expect(app.opened, 2);
  });

  testWidgets('counts a link opened while held only once', (tester) async {
    final app = await _App.start(tester);
    await app.open(_invite);
    await app.open(_invite);

    expect(app.opened, 1);
    await app.signIn();
    await app.register();
    expect(app.opened, 1);
  });

  testWidgets('counts a direct URL before authentication once', (tester) async {
    final app = await _App.start(tester, initialLocation: _invite);
    expect(app.opened, 1);

    await app.signIn();
    await app.register();

    expect(app.repository.joined, ['invite-a']);
    expect(app.opened, 1);
  });

  testWidgets('counts a direct URL of a registered user once', (tester) async {
    final app = await _App.start(
      tester,
      signedIn: true,
      registered: true,
      initialLocation: _invite,
    );
    await app.settle();

    expect(app.repository.joined, ['invite-a']);
    expect(app.opened, 1);
  });

  testWidgets('does not count a retry as opening', (tester) async {
    final app = await _App.start(tester, signedIn: true, registered: true);
    app.repository.error = Exception('offline');
    await app.open(_invite);

    await tester.tap(find.text('再試行'));
    await app.settle();

    expect(app.repository.joined, ['invite-a', 'invite-a']);
    expect(app.opened, 1);
  });

  testWidgets('processes a later invite while the first is pending', (
    tester,
  ) async {
    final app = await _App.start(
      tester,
      signedIn: true,
      registered: true,
    );
    final first = Completer<JoinGroupErrorCode?>();
    final second = Completer<JoinGroupErrorCode?>();
    app.repository.results['invite-a'] = first.future;
    app.repository.results['invite-b'] = second.future;
    await app.open(_invite, settle: false);
    await app.open('/share_link/invite-b', settle: false);

    first.complete(JoinGroupErrorCode.invalidDate);
    await app.settle(steps: 3);
    expect(app.location, '/share_link/invite-b');
    expect(find.byType(ShareLinkPage), findsOneWidget);
    second.complete(JoinGroupErrorCode.invalidDate);
    await app.settle();

    expect(app.repository.joined, ['invite-a', 'invite-b']);
  });
}

/// 実物の router と deep link の受け口を組み合わせたアプリ
class _App {
  _App._(this.tester);

  final WidgetTester tester;
  final auth = StreamController<AuthStatus?>.broadcast();
  final user = StreamController<User?>.broadcast();
  final links = StreamController<Uri>.broadcast();
  final repository = _FakeGroupRepository();
  late final ProviderContainer container;

  AuthStatus? _auth;
  User? _user;

  final analytics = RecordingAnalyticsService();

  int get opened => analytics.events.whereType<InviteOpened>().length;

  String? get pending => container.read(pendingRouteProvider);

  String get location => container
      .read(goRouterProvider)
      .routerDelegate
      .currentConfiguration
      .uri
      .toString();

  static Future<_App> start(
    WidgetTester tester, {
    bool cold = false,
    bool signedIn = false,
    bool registered = false,
    String? initialLocation,
  }) async {
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);
    final app = _App._(tester)
      .._auth = signedIn ? _authStatus : null
      .._user = registered ? _registeredUser : null;
    app.container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        initialLocationProvider.overrideWithValue(initialLocation),
        analyticsServiceProvider.overrideWithValue(app.analytics),
        authStatusProvider.overrideWith(
          (ref) => app._replay(app.auth, () => app._auth),
        ),
        userRepositoryProvider.overrideWithValue(_FakeUserRepository(app)),
        deepLinkServiceProvider.overrideWithValue(_FakeDeepLinkService(app)),
        groupRepositoryProvider.overrideWithValue(app.repository),
        userSessionRepositoryProvider.overrideWithValue(
          _FakeUserSessionRepository(),
        ),
        themeRepositoryProvider.overrideWithValue(_FakeThemeRepository()),
        currentGroupProvider.overrideWith((ref) => null),
        joinGroupsProvider.overrideWith((ref) => null),
      ],
    );
    addTearDown(app.container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: app.container,
        child: Nested(
          children: const [
            _AppTranslation(),
            DesignsystemTranslationProvider(),
            ApplicationTranslationProvider(),
          ],
          child: const _Router(),
        ),
      ),
    );
    // cold start では認証情報より先にリンクが届く
    if (!cold) {
      await app.restore();
    }
    return app;
  }

  /// 起動時点の認証情報を流す
  Future<void> restore() async {
    _restored = true;
    auth.add(_auth);
    user.add(_user);
    await settle();
  }

  bool _restored = false;

  /// 後から購読しても最新の値を受け取れるストリーム
  Stream<T> _replay<T>(StreamController<T> source, T Function() latest) =>
      Stream.multi((controller) {
        if (_restored) {
          controller.add(latest());
        }
        final subscription = source.stream.listen(controller.add);
        controller.onCancel = subscription.cancel;
      });

  Future<void> open(String path, {bool settle = true}) async {
    links.add(Uri.parse('https://example.com$path'));
    await tester.pump();
    if (!_restored && !settle) {
      return;
    }
    if (!_restored) {
      await tester.pump(const Duration(milliseconds: 100));
      await restore();
    } else if (settle) {
      await this.settle();
    } else {
      await this.settle(steps: 3);
    }
  }

  void emitAuth({required bool signedIn, String userId = 'member'}) {
    _auth = signedIn ? _authStatus.copyWith(userId: UserId(userId)) : null;
    if (!signedIn) {
      _user = null;
      user.add(null);
    }
    auth.add(_auth);
  }

  void emitUser({
    required bool registered,
    String? name,
    List<GroupId> joinGroupIds = const [],
  }) {
    _user = registered
        ? _registeredUser.copyWith(name: name, joinGroupIds: joinGroupIds)
        : null;
    user.add(_user);
  }

  Future<void> signIn() {
    emitAuth(signedIn: true);
    return settle();
  }

  Future<void> register() {
    emitUser(registered: true);
    return settle();
  }

  /// ローディング表示が回り続けるため、`pumpAndSettle`は使わない
  Future<void> settle({int steps = 20}) async {
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // 参加成功のダイアログは閉じる
    final ok = find.text('OK');
    if (ok.evaluate().isNotEmpty) {
      await tester.tap(ok.first);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
  }
}

final _authStatus = AuthStatus(
  userId: UserId('member'),
  isAnonymous: false,
  linkedGoogle: true,
  linkedApple: false,
);

final _registeredUser = User(
  id: UserId('member'),
  ageGroup: AgeGroup.adult,
  joinGroupIds: const [],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _AppTranslation extends SingleChildStatelessWidget {
  const _AppTranslation();

  @override
  Widget buildWithChild(BuildContext context, Widget? child) =>
      TranslationProvider(child: child ?? const SizedBox.shrink());
}

class _Router extends ConsumerWidget {
  const _Router();

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    routerConfig: ref.watch(goRouterProvider),
    locale: const Locale('ja'),
    supportedLocales: AppLocaleUtils.supportedLocales,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (_, child) => Nested(
      children: const [
        ResponsiveAutoScaleBox(),
        AppReactiveFormConfig(),
        DynamicLinkListener(),
      ],
      child: child,
    ),
  );
}

class _FakeDeepLinkService implements DeepLinkService {
  _FakeDeepLinkService(this.app);

  final _App app;

  @override
  Stream<Uri> fetchDynamicLink() => app.links.stream;

  @override
  Future<Uri?> fetchInitialLink() => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserRepository implements UserRepository {
  _FakeUserRepository(this.app);

  final _App app;

  @override
  Stream<User?> fetch({required UserId userId}) =>
      app._replay(app.user, () => app._user);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserSessionRepository implements UserSessionRepository {
  @override
  GroupId? fetchCurrentGroupId() => null;

  @override
  ViewLayout? fetchItemsPageViewLayout() => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeThemeRepository implements ThemeRepository {
  @override
  UIStyle? fetchUIStyle() => null;

  @override
  ThemeColor? fetchThemeColor() => null;

  @override
  AppThemeMode? fetchThemeMode() => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGroupRepository implements GroupRepository {
  final joined = <String>[];
  final results = <String, Future<JoinGroupErrorCode?>>{};
  GroupId? linkGroupId;
  Exception? error;

  @override
  Future<JoinGroupErrorCode?> joinGroup({required ShareLinkId shareLinkId}) {
    joined.add(shareLinkId.value);
    // 実際の通信と同じく、画面の切り替えが終わってから応答する
    return Future.delayed(
      const Duration(milliseconds: 500),
      () => error == null ? results[shareLinkId.value] : throw error!,
    );
  }

  @override
  Stream<Group?> fetch({required GroupId groupId}) => Stream.value(null);

  @override
  Stream<ShareLink?> fetchShareLink({required ShareLinkId shareLinkId}) {
    final groupId = linkGroupId;
    return Stream.value(
      groupId == null
          ? null
          : ShareLink(
              id: shareLinkId,
              groupId: groupId,
              validDays: 3,
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
