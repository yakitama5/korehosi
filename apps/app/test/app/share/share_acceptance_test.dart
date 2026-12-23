import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_app/app/routes/src/providers/go_router_provider.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_share/core.dart';
import 'package:infrastructure_shared_preferences/common.dart';
import 'package:infrastructure_shared_preferences/share.dart';
import 'package:logger/logger.dart';
import 'package:packages_core/util.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/share.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test_utils/src/incoming_share_app.dart';

const _url = 'https://example.com/item';
const _second = 'https://example.invalid/second';
const _name = '秘密の贈り物';
const _channel = MethodChannel(incomingShareChannelName);

/// native側の保留を代わりに持つ
class _Native {
  _Native(this.tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      switch (call.method) {
        case 'getPending':
          return entries.toList();
        case 'ack':
          final id = (call.arguments as Map)['id'] as String;
          acks.add(id);
          entries.removeWhere((entry) => entry['id'] == id);
        case 'clear':
          entries.clear();
      }
      return null;
    });
  }

  final WidgetTester tester;
  final entries = <Map<String, Object>>[];
  final acks = <String>[];
  int _sequence = 0;

  void add(String text, DateTime receivedAt, {String? id}) => entries.add({
    'v': 1,
    'kind': 'text',
    'id': id ?? 'receipt${_sequence++}',
    'receivedAt': receivedAt.millisecondsSinceEpoch,
    'source': 'android_send',
    'text': text,
  });

  /// 新着の合図
  Future<void> arrive() => tester.binding.defaultBinaryMessenger
      .handlePlatformMessage(
        _channel.name,
        _channel.codec.encodeMethodCall(const MethodCall('onIncomingShare')),
        (_) {},
      );
}

enum _Launch { cold, warm, resume }

enum _Member {
  registered,
  unauthenticated,
  unregistered,
  noCurrentGroup,
  twoGroups,
}

/// 実物の受け口・保存・ルーティングで、共有の受信から保存までを確認する
void main() {
  late SharedPreferences preferences;
  late _Native native;
  final logs = <String>[];

  void onLog(OutputEvent event) => logs.addAll(event.lines);

  setUp(() async {
    unawaited(LocaleSettings.setLocaleRaw('ja'));
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    logs.clear();
  });

  /// URL入りのフォームを開いた回数
  var opened = 0;

  Future<ShareApp> start(
    WidgetTester tester, {
    _Member member = _Member.registered,
    void Function(ShareApp app)? prepare,
    DateTime? now,
  }) async {
    final app = await ShareApp.start(
      tester,
      signedIn: member != _Member.unauthenticated,
      registered:
          member != _Member.unauthenticated && member != _Member.unregistered,
      groupNames: member == _Member.twoGroups ? ['家族', '友達'] : ['家族'],
      prepare: (app) {
        if (member == _Member.registered) {
          app.session.currentGroupId = app.groups.keys.first;
        }
        if (now != null) {
          app.now = now;
        }
        prepare?.call(app);
      },
      shareOverrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        incomingShareReceiverProvider.overrideWith(
          (ref) => MethodChannelIncomingShareReceiver(),
        ),
        pendingIncomingShareStoreProvider.overrideWith(
          SharedPreferencesPendingIncomingShareStore.new,
        ),
      ],
    );
    return app;
  }

  /// 起動後の遷移で、作成フォームを開いた回数を数える
  void countForms(ShareApp app) {
    opened = app.location == '/items/edit' ? 1 : 0;
    var last = app.location;
    final delegate = app.container.read(goRouterProvider).routerDelegate;
    void listener() {
      final location = app.location;
      if (location == '/items/edit' && last != location) {
        opened++;
      }
      last = location;
    }

    delegate.addListener(listener);
    addTearDown(() => delegate.removeListener(listener));
  }

  Finder field(String label) => find.byWidgetPredicate(
    (widget) =>
        widget is TextField &&
        (widget.decoration?.labelText?.startsWith(label) ?? false),
  );
  String? urlText(WidgetTester tester) => find.byType(TextField).evaluate()
          .isEmpty
      ? null
      : tester.widget<TextField>(field('URL')).controller?.text;

  Future<void> save(ShareApp app) async {
    await app.tester.enterText(field('ほしいものの名前'), _name);
    await app.tester.tap(find.byType(SaveButton));
    await app.settle();
  }

  void expectNothingKept(ShareApp app) {
    expect(app.shares.pending, isNull);
    expect(app.shares.draft, isNull);
  }

  for (final launch in _Launch.values) {
    for (final member in _Member.values) {
      testWidgets('opens once: ${launch.name}, ${member.name}', (tester) async {
        native = _Native(tester);
        final received = DateTime(2026, 12, 23, 12);
        if (launch == _Launch.cold) {
          native.add(_url, received);
        }
        final app = await start(tester, member: member);
        countForms(app);
        if (launch != _Launch.cold) {
          native.add(_url, received);
          if (launch == _Launch.warm) {
            await native.arrive();
            await app.settle();
          } else {
            await app.resume();
          }
        }

        switch (member) {
          case _Member.unauthenticated:
            await app.signIn();
            await app.register();
          case _Member.unregistered:
            await app.register();
          case _Member.twoGroups:
            await app.tap('友達');
          case _Member.registered || _Member.noCurrentGroup:
            break;
        }

        expect(app.location, '/items/edit');
        expect(urlText(tester), _url);
        expect(native.acks, ['receipt0']);
        await app.resume();
        expect(opened, 1);
        await save(app);
        expect(app.items.added, hasLength(1));
        expectNothingKept(app);
      });
    }
  }

  for (final (name, result) in [
    (
      'success',
      const UrlMetadataSuccess(UrlMetadata(title: _name)) as UrlMetadataResult,
    ),
    ('failure', const UrlMetadataError(UrlMetadataFailure.failed)),
    ('timeout', const UrlMetadataError(UrlMetadataFailure.timeout)),
    ('offline', const UrlMetadataError(UrlMetadataFailure.offline)),
  ]) {
    testWidgets('saves once when metadata is $name', (tester) async {
      native = _Native(tester)..add(_url, DateTime(2026, 12, 23, 12));
      final app = await start(
        tester,
        prepare: (app) => app.metadata.handler = (_) async => result,
      );

      await save(app);

      expect(app.items.added.single[#urls], [_url]);
      expectNothingKept(app);
      expect(app.location, '/items');
    });
  }

  testWidgets('waits for the form before the next share', (tester) async {
    native = _Native(tester);
    final app = await start(tester);
    countForms(app);
    native.add(_url, app.now);
    await native.arrive();
    await app.settle();
    native.add(_second, app.now);
    await native.arrive();
    await app.settle();

    expect(urlText(tester), _url);
    await save(app);

    expect(urlText(tester), _second);
    expect(opened, 2);
    expect(native.acks, ['receipt0', 'receipt1']);
  });

  testWidgets('opens only the latest of two waiting shares', (tester) async {
    native = _Native(tester)
      ..add(_url, DateTime(2026, 12, 23, 11))
      ..add(_second, DateTime(2026, 12, 23, 12));
    final app = await start(tester);

    expect(urlText(tester), _second);
    await save(app);
    expect(app.location, '/items');
    expect(native.acks, ['receipt0', 'receipt1']);
  });

  testWidgets('ignores a resent receipt but not a new one', (tester) async {
    native = _Native(tester)
      ..add(_url, DateTime(2026, 12, 23, 12), id: 'same');
    final app = await start(tester);
    await save(app);

    native.add(_url, app.now, id: 'same');
    await native.arrive();
    await app.settle();
    expect(app.location, '/items');

    native.add(_url, app.now, id: 'other');
    await native.arrive();
    await app.settle();
    expect(app.location, '/items/edit');
    expect(native.acks, ['same', 'same', 'other']);
  });

  testWidgets('keeps the URL on cancel and saves after resuming', (
    tester,
  ) async {
    native = _Native(tester)..add(_url, DateTime(2026, 12, 23, 12));
    final app = await start(tester);
    await app.router.back();
    await app.tap('あとで続ける');
    expect(app.shares.draft, isNotNull);

    await app.resume();
    await app.tap('再開');

    expect(urlText(tester), _url);
    await save(app);
    expectNothingKept(app);
  });

  testWidgets('drops the URL on discard', (tester) async {
    native = _Native(tester)..add(_url, DateTime(2026, 12, 23, 12));
    final app = await start(tester);
    await app.router.back();
    await app.tap('破棄');

    await app.resume();

    expect(app.location, '/items');
    expect(find.byType(AlertDialog), findsNothing);
    expectNothingKept(app);
  });

  testWidgets('drops an expired share', (tester) async {
    native = _Native(tester)..add(_url, DateTime(2026, 12, 22, 11));
    final app = await start(tester);

    expect(app.location, '/items');
    expectNothingKept(app);
    expect(native.acks, ['receipt0']);
  });

  testWidgets('asks to resume after the app is recreated', (tester) async {
    native = _Native(tester)..add(_url, DateTime(2026, 12, 23, 12));
    await start(tester);
    // プロセスの終了の代わりに、画面と状態を作り直す
    await tester.pumpWidget(const SizedBox());

    final app = await start(tester);

    expect(find.text('前に共有したURLが残っています'), findsOneWidget);
    await app.tap('再開');
    expect(urlText(tester), _url);
  });

  testWidgets('drops shares when signed out', (tester) async {
    native = _Native(tester)..add(_url, DateTime(2026, 12, 23, 12));
    final app = await start(tester);

    await app.expireAuth();

    expectNothingKept(app);
    expect(native.entries, isEmpty);
    expect(preferences.getString('INCOMING_SHARE'), isNull);
  });

  testWidgets('joins the invite before opening the share', (tester) async {
    native = _Native(tester);
    final app = await start(tester, member: _Member.unauthenticated);
    app.links.add(Uri.parse('https://example.com/share_link/invite-a'));
    native.add(_url, app.now);
    await native.arrive();
    await app.signIn();
    await app.register();

    expect(app.joinedInvites, ['invite-a']);
    expect(app.location, '/share_link/:shareLinkId');
    expect(app.shares.pending, isNotNull);
  });

  testWidgets('does not record the URL or the name', (tester) async {
    Logger.addOutputListener(onLog);
    addTearDown(() => Logger.removeOutputListener(onLog));
    final printed = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
    native = _Native(tester)..add(_url, DateTime(2026, 12, 23, 12));
    final app = await start(
      tester,
      prepare: (app) => app.metadata.handler = (_) async =>
          const UrlMetadataSuccess(UrlMetadata(title: _name)),
    );
    native
      ..add('$_second no', app.now)
      ..add('ftp://example.invalid/x', app.now);
    await native.arrive();
    await app.settle();
    await save(app);

    // 記録を捕まえられていることを確かめる
    logger.w('captured');
    debugPrint = printed;
    final recorded = [
      ...logs,
      for (final event in app.analytics)
        [event.memberName, ...event.positionalArguments, event.namedArguments],
    ].join('\n');
    expect(recorded, contains('captured'));
    for (final secret in ['example.com', 'example.invalid', _name]) {
      expect(recorded, isNot(contains(secret)));
    }
  });
}
