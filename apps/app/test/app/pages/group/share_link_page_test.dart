import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/group/share_link_page.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart';
import 'package:packages_application/user.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/user.dart';

void main() {
  setUp(() => LocaleSettings.setLocaleRaw('ja'));

  const openGroup = 'このグループを開く';
  const showGroups = 'グループ一覧へ';
  const retry = '再試行';
  final cases = <(String, Object, String, String, List<String>)>[
    (
      'invalid link',
      JoinGroupErrorCode.invalidRequest,
      '招待リンクが正しくありません',
      '途中で切れていないか',
      [showGroups],
    ),
    (
      'expired link',
      JoinGroupErrorCode.invalidDate,
      '招待リンクの有効期限が切れています',
      'もう一度発行してもらって',
      [showGroups],
    ),
    (
      'joined group',
      JoinGroupErrorCode.joinedGroup,
      'すでに参加しています',
      'このグループにはすでに参加しています',
      [openGroup, showGroups],
    ),
    (
      'group limit',
      JoinGroupErrorCode.overCount,
      '参加できるグループの上限です',
      '脱退して',
      [showGroups, retry],
    ),
    (
      'not authenticated',
      JoinGroupErrorCode.notAuth,
      'ログイン情報を確認できません',
      'もう一度お試しください',
      [retry, showGroups],
    ),
    (
      'communication failure',
      Exception('secret detail'),
      '参加できたか確認できませんでした',
      '通信環境を確認して',
      [retry, showGroups],
    ),
  ];

  for (final (name, outcome, title, message, buttons) in cases) {
    testWidgets('shows the result and actions for $name', (tester) async {
      final repository = _FakeGroupRepository(outcome);
      await _pump(tester, repository);

      expect(find.text(title), findsOneWidget);
      expect(find.textContaining(message), findsOneWidget);
      for (final label in [openGroup, showGroups, retry]) {
        expect(
          find.text(label),
          buttons.contains(label) ? findsOneWidget : findsNothing,
          reason: label,
        );
      }
      expect(find.textContaining('secret detail'), findsNothing);
    });

    testWidgets('fits a small screen with large text for $name', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 480)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _pump(tester, _FakeGroupRepository(outcome));

      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('hides the group button when the group is unknown', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeGroupRepository(
        JoinGroupErrorCode.joinedGroup,
        linkGroupId: GroupId('other'),
      ),
    );

    expect(find.text(openGroup), findsNothing);
    expect(find.text(showGroups), findsOneWidget);
  });

  testWidgets('retries once even when tapped repeatedly', (tester) async {
    final repository = _FakeGroupRepository(Exception('offline'));
    await _pump(tester, repository);
    final pending = Completer<JoinGroupErrorCode?>();
    repository.outcome = pending.future;

    await tester.tap(find.text(retry));
    await tester.tap(find.text(retry));
    await tester.pump();

    expect(repository.joinCount, 2);
    expect(find.byType(ExpressiveLoadingIndicator), findsOneWidget);
    pending.complete(JoinGroupErrorCode.joinedGroup);
    await tester.pumpAndSettle();
    expect(find.text('すでに参加しています'), findsOneWidget);
  });
}

Future<void> _pump(WidgetTester tester, _FakeGroupRepository repository) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ShareLinkPageProviders.idProvider.overrideWithValue(
          ShareLinkId('invite'),
        ),
        groupRepositoryProvider.overrideWithValue(repository),
        deepLinkServiceProvider.overrideWithValue(_FakeDeepLinkService()),
        authUserProvider.overrideWith(
          (ref) => User(
            id: UserId('member'),
            ageGroup: AgeGroup.adult,
            joinGroupIds: [GroupId('group')],
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('ja'),
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (_, child) => ResponsiveAutoScaleBox(child: child),
        home: const ShareLinkPage(),
      ),
    ),
  );
  // 読み込み表示は回り続けるため、結果が出るまで時間を進める
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

class _FakeDeepLinkService implements DeepLinkService {
  @override
  Stream<Uri> fetchDynamicLink() => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGroupRepository implements GroupRepository {
  _FakeGroupRepository(this.outcome, {this.linkGroupId});

  /// エラーコード、例外、または後で返す応答
  Object outcome;
  final GroupId? linkGroupId;
  int joinCount = 0;

  @override
  Future<JoinGroupErrorCode?> joinGroup({
    required ShareLinkId shareLinkId,
  }) async {
    joinCount++;
    return switch (outcome) {
      final JoinGroupErrorCode code => code,
      final Future<JoinGroupErrorCode?> response => await response,
      final Exception error => throw error,
      _ => null,
    };
  }

  @override
  Stream<ShareLink?> fetchShareLink({required ShareLinkId shareLinkId}) =>
      Stream.value(
        ShareLink(
          id: shareLinkId,
          groupId: linkGroupId ?? GroupId('group'),
          validDays: 3,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
