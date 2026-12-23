import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/importer.dart';
import 'package:flutter_app/app/routes/src/background_notification_click_listener.dart';
import 'package:flutter_app/app/routes/src/dynamic_link_listener.dart';
import 'package:flutter_app/app/routes/src/incoming_share_listener.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart';
import 'package:nested/nested.dart';
import 'package:packages_application/common.dart';
import 'package:packages_application/i18n.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/share.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/i18n.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/notification.dart';
import 'package:packages_domain/user.dart';
import 'package:version/version.dart';

import 'recording_analytics_service.dart';

/// 実物の router と共有の受け口を組み合わせたアプリ
class ShareApp {
  ShareApp._(this.tester);

  final WidgetTester tester;
  // テストの終了とともに破棄するため閉じない
  // ignore_for_file: close_sinks
  final auth = StreamController<AuthStatus?>.broadcast();
  final user = StreamController<User?>.broadcast();
  final links = StreamController<Uri>.broadcast();
  final metadata = FakeUrlMetadataService();
  final notifications = StreamController<NotificationMessage>.broadcast();
  NotificationMessage? initialNotification;
  final receiver = FakeReceiver();
  final images = FakeImageStore();
  final store = FakeStore();
  final items = FakeItemRepository();
  final session = FakeSessionRepository();
  final groups = <GroupId, Group>{};
  final joinedInvites = <String>[];
  final analytics = RecordingAnalyticsService();
  final versions = FakeAppVersionRepository();
  DateTime now = DateTime(2026, 12, 23, 12);
  late final ProviderContainer container;

  AuthStatus? _auth;
  User? _user;
  bool _restored = false;

  String get location => container
      .read(goRouterProvider)
      .routerDelegate
      .currentConfiguration
      .fullPath;

  GoRouterHandle get router => GoRouterHandle(this);

  IncomingShareState get shares => container.read(incomingSharesProvider);

  GroupId? get currentGroupId => session.currentGroupId;

  static Future<ShareApp> start(
    WidgetTester tester, {
    bool signedIn = true,
    bool registered = true,
    List<String> groupNames = const ['家族'],
    List<String> shared = const [],
    void Function(ShareApp app)? prepare,
    // 受信の受け口と保存に実物を使う場合に指定する
    List<Override>? shareOverrides,
  }) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = ShareApp._(tester);
    for (final (index, name) in groupNames.indexed) {
      final group = _group('group$index', name);
      app.groups[group.id] = group;
    }
    app
      .._auth = signedIn ? _authStatus : null
      .._user = registered ? app._registeredUser : null;
    for (final url in shared) {
      app.receiver.add(url, app.now);
    }
    prepare?.call(app);

    app.container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        initialLocationProvider.overrideWithValue(null),
        authStatusProvider.overrideWith(
          (ref) => app._replay(app.auth, () => app._auth),
        ),
        userRepositoryProvider.overrideWithValue(_FakeUserRepository(app)),
        deepLinkServiceProvider.overrideWithValue(_FakeDeepLinkService(app)),
        groupRepositoryProvider.overrideWithValue(_FakeGroupRepository(app)),
        itemRepositoryProvider.overrideWithValue(app.items),
        userSessionRepositoryProvider.overrideWithValue(app.session),
        themeRepositoryProvider.overrideWithValue(_FakeThemeRepository()),
        analyticsServiceProvider.overrideWithValue(app.analytics),
        messagingServiceProvider.overrideWithValue(_FakeMessaging()),
        appBuildConfigProvider.overrideWithValue(_config),
        appVersionRepositoryProvider.overrideWithValue(app.versions),
        clockProvider.overrideWithValue(() => app.now),
        notificationMessageProvider.overrideWith(
          (ref) => app.notifications.stream,
        ),
        initialNotificationMessageProvider.overrideWith(
          (ref) => app.initialNotification,
        ),
        ...shareOverrides ??
            [
              incomingShareReceiverProvider.overrideWithValue(app.receiver),
              pendingIncomingShareStoreProvider.overrideWithValue(app.store),
            ],
        urlMetadataServiceProvider.overrideWithValue(app.metadata),
        sharedImageStoreProvider.overrideWithValue(app.images),
        // 取得結果のキャッシュはタイマーが残るため、一覧は空にする
        searchItemsProvider.overrideWith((ref, page) => PageInfo.empty()),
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
    await app.restore();
    return app;
  }

  /// 起動時点の認証情報を流す
  Future<void> restore() async {
    _restored = true;
    auth.add(_auth);
    user.add(_user);
    await settle();
  }

  Stream<T> _replay<T>(StreamController<T> source, T Function() latest) =>
      Stream.multi((controller) {
        if (_restored) {
          controller.add(latest());
        }
        final subscription = source.stream.listen(controller.add);
        controller.onCancel = subscription.cancel;
      });

  User get _registeredUser => User(
    id: UserId('member'),
    ageGroup: AgeGroup.adult,
    joinGroupIds: groups.keys.toList(),
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  Future<void> signIn({String userId = 'member'}) {
    _auth = _authStatus.copyWith(userId: UserId(userId));
    auth.add(_auth);
    return settle();
  }

  /// ログアウト操作を経ずに認証が切れる
  Future<void> expireAuth() {
    _auth = null;
    _user = null;
    user.add(null);
    auth.add(null);
    return settle();
  }

  Future<void> register() {
    _user = _registeredUser;
    user.add(_user);
    return settle();
  }

  /// 起動中のアプリへ共有する
  Future<void> share(String text) {
    receiver
      ..add(text, now)
      ..arrive();
    return settle();
  }

  /// 前面復帰
  Future<void> resume() async {
    const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await settle();
  }

  Future<void> tap(String text) async {
    await tester.tap(find.text(text).last);
    await settle();
  }

  /// ローディング表示が回り続けるため、`pumpAndSettle`は使わない
  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

/// テストからの画面遷移
class GoRouterHandle {
  GoRouterHandle(this.app);

  final ShareApp app;

  Future<void> go(String location) {
    app.container.read(goRouterProvider).go(location);
    return app.settle();
  }

  /// 戻る操作
  Future<void> back() async {
    await app.tester.binding.handlePopRoute();
    await app.settle();
  }
}

Group _group(String id, String name) => Group(
  id: GroupId(id),
  name: name,
  joinUids: [UserId('member')],
  ownerUid: UserId('member'),
  premium: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final _config = AppBuildConfig(
  appName: 'test',
  packageName: 'test',
  version: Version(1, 0, 0),
  buildNumber: '1',
  buildSignature: '',
  flavor: Flavor.dev,
);

final _authStatus = AuthStatus(
  userId: UserId('member'),
  isAnonymous: false,
  linkedGoogle: true,
  linkedApple: false,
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
    scaffoldMessengerKey: SnackBarManager.rootScaffoldMessengerKey,
    builder: (_, child) => Nested(
      children: const [
        ResponsiveAutoScaleBox(),
        LoaderOverlay(),
        AppUpdateListener(),
        AppReactiveFormConfig(),
        DynamicLinkListener(),
        BackgroundNotificationClickListener(),
        IncomingShareListener(),
      ],
      child: child,
    ),
  );
}

/// 配信中のバージョン。アプリは1.0.0
class FakeAppVersionRepository implements AppVersionRepository {
  Version _forceUpdate = Version(0, 0, 0);
  Version _latest = Version(0, 0, 0);
  final _changes = StreamController<void>.broadcast();

  void publish({Version? forceUpdate, Version? latest}) {
    _forceUpdate = forceUpdate ?? _forceUpdate;
    _latest = latest ?? _latest;
    _changes.add(null);
  }

  @override
  Stream<Version> listenForceUpdateAppVersion() => _listen(() => _forceUpdate);

  @override
  Stream<Version> listenLatestAppVersion() => _listen(() => _latest);

  Stream<Version> _listen(Version Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }
}

class FakeReceiver implements IncomingShareReceiver {
  final entries = <RawIncomingShare>[];
  final _arrivals = StreamController<void>.broadcast();
  int _sequence = 0;

  void add(String text, DateTime receivedAt) => entries.add(
    RawIncomingShare(
      v: 1,
      kind: 'text',
      id: IncomingShareId('share${_sequence++}'),
      receivedAt: receivedAt,
      source: IncomingShareSource.androidSend,
      text: text,
    ),
  );

  void arrive() => _arrivals.add(null);

  @override
  Stream<void> get arrivals => _arrivals.stream;

  @override
  Future<List<RawIncomingShare>> fetchPending() async => [...entries];

  @override
  Future<void> ack(IncomingShareId id) async =>
      entries.removeWhere((e) => e.id == id);

  @override
  Future<void> clear() async => entries.clear();
}

class FakeStore implements PendingIncomingShareStore {
  IncomingShareState state = const IncomingShareState();

  @override
  IncomingShareState read() => state;

  @override
  Future<void> write(IncomingShareState value) async => state = value;
}

class FakeSessionRepository implements UserSessionRepository {
  GroupId? currentGroupId;

  @override
  GroupId? fetchCurrentGroupId() => currentGroupId;

  @override
  Future<void> setCurrentGroupId({required GroupId groupId}) async =>
      currentGroupId = groupId;

  @override
  ViewLayout? fetchItemsPageViewLayout() => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeItemRepository implements ItemRepository {
  final added = <Map<Symbol, Object?>>[];
  bool failAdd = false;

  /// 登録済みのほしい物
  final saved = <Item>[];

  /// 重複の確認を要求された回数
  int duplicateChecks = 0;
  Future<void> Function()? beforeDuplicateResult;

  @override
  Future<List<Item>> findByNormalizedUrls({
    required GroupId groupId,
    required AgeGroup ageGroup,
    required Set<String> urls,
  }) async {
    duplicateChecks++;
    await beforeDuplicateResult?.call();
    return [
      for (final item in saved)
        if (item.urls!.map(normalizeItemUrl).any(urls.contains)) item,
    ];
  }

  @override
  Future<Item?> fetchByGroupIdAndItemId({
    required GroupId groupId,
    required ItemId itemId,
    required AgeGroup ageGroup,
  }) async => saved.where((item) => item.id == itemId).firstOrNull;

  @override
  Future<PageInfo<Item>> searchItems({
    ItemsCursor? cursor,
    required int pageSize,
    required GroupId groupId,
    required AgeGroup ageGroup,
    required ItemsSearchQuery query,
  }) async => PageInfo.empty();

  @override
  Future<List<String>> fetchWanterNameHistories({
    required GroupId groupId,
  }) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #add) {
      return super.noSuchMethod(invocation);
    }
    added.add(invocation.namedArguments);
    if (failAdd) {
      return Future<Item>.error(Exception('add failed'));
    }
    return Future.syncValue(
      Item(
        id: ItemId('new'),
        name: invocation.namedArguments[#name]! as String,
        wishRank: 0,
        purchaseStatus: PurchaseStatus.notPurchased,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
  }
}

class _FakeDeepLinkService implements DeepLinkService {
  _FakeDeepLinkService(this.app);

  final ShareApp app;

  @override
  Stream<Uri> fetchDynamicLink() => app.links.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserRepository implements UserRepository {
  _FakeUserRepository(this.app);

  final ShareApp app;

  @override
  Stream<User?> fetch({required UserId userId}) =>
      app._replay(app.user, () => app._user);

  @override
  Stream<List<User>> fetchByGroupId({required GroupId groupId}) =>
      Stream.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGroupRepository implements GroupRepository {
  _FakeGroupRepository(this.app);

  final ShareApp app;

  @override
  Stream<Group?> fetch({required GroupId groupId}) =>
      Stream.value(app.groups[groupId]);

  @override
  Stream<ShareLink?> fetchShareLink({required ShareLinkId shareLinkId}) =>
      Stream.value(null);

  @override
  Future<JoinGroupErrorCode?> joinGroup({
    required ShareLinkId shareLinkId,
  }) async {
    app.joinedInvites.add(shareLinkId.value);
    return JoinGroupErrorCode.invalidDate;
  }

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

class _FakeMessaging implements MessagingService {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class FakeUrlMetadataService implements UrlMetadataService {
  /// 取得を要求されたURL
  final requests = <Uri>[];

  /// 中断を要求されたURL
  final aborted = <Uri>[];

  Future<UrlMetadataResult> Function(Uri url) handler = (_) async =>
      const UrlMetadataSuccess(UrlMetadata());

  @override
  Future<UrlMetadataResult> fetch(Uri url, {Future<void>? abortTrigger}) {
    requests.add(url);
    unawaited(abortTrigger?.then((_) => aborted.add(url)));
    return handler(url);
  }
}

class FakeImageStore implements SharedImageStore {
  /// 取り込みの結果
  SharedImageImport result = const SharedImageImported(
    SharedImage(fileName: 'image.png', mimeType: 'image/png'),
  );

  /// 取り込み後の画像の場所
  String? path;

  Set<IncomingShareId> retained = {};

  @override
  Future<SharedImageImport> import(
    IncomingShareId id,
    String sourcePath,
  ) async => result;

  @override
  String? pathOf(IncomingShareId id, SharedImage image) => path;

  @override
  Future<void> retain(Set<IncomingShareId> ids) async => retained = ids;
}
