import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/app.dart';
import 'package:flutter_app/app/routes/importer.dart';
import 'package:flutter_app/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:patrol/patrol.dart';

/// 招待リンクを開いてから登録を終えるまでの端末テスト
///
/// 参加用の Functions は App Check が必須のため、参加の成功は確認しない。
/// 招待画面へ戻ることまでを確認する。Branch と OS の連携も対象外。
const _inviteLocation = '/share_link/e2e-missing';
const _timeout = Duration(seconds: 20);

void main() {
  patrolTest('登録後に招待画面へ戻り、結果から一覧へ移れる', ($) async {
    await _openInviteSignedOut($);

    await _register($);
    await $('グループ一覧へ').waitUntilVisible(
      // The first emulator-backed transaction is slower on a cold CI runner.
      timeout: const Duration(seconds: 90),
    );
    await $('グループ一覧へ').tap();
    await $('参加中のグループ').waitUntilVisible(timeout: _timeout);
  });

  patrolTest('招待をキャンセルすると登録後はほしいもの一覧になる', ($) async {
    await _openInviteSignedOut($);

    await $('キャンセル').tap();
    expect($('キャンセル'), findsNothing);
    await _register($);
    await $('ほしいものを追加').waitUntilVisible(
      timeout: const Duration(seconds: 90),
    );
  });
}

Future<void> _openInviteSignedOut(PatrolIntegrationTester $) async {
  expect(
    const bool.fromEnvironment('useFirebaseEmulators'),
    isTrue,
    reason: 'This flow writes test data and must use Firebase emulators.',
  );
  final platformDispatcher = $.tester.platformDispatcher
    ..localeTestValue = const Locale('ja')
    ..localesTestValue = const [Locale('ja')];
  addTearDown(() {
    platformDispatcher
      ..clearLocaleTestValue()
      ..clearLocalesTestValue();
  });
  await app.main();
  await FirebaseAuth.instance.signOut();
  await $.pumpAndSettle(timeout: const Duration(seconds: 30));

  ProviderScope.containerOf(
    $.tester.element(find.byType(App)),
  ).read(goRouterProvider).go(_inviteLocation);

  await $('はじめる').waitUntilVisible(timeout: _timeout);
  await $('キャンセル').waitUntilVisible(timeout: _timeout);
}

Future<void> _register(PatrolIntegrationTester $) async {
  await $('はじめる').tap();
  await $(FilledButton).first.waitUntilVisible(timeout: _timeout);
  await $(FilledButton).first.tap();
  await $(TextField).first.waitUntilVisible(timeout: _timeout);
  await $(TextField).first.enterText('E2Eユーザー');
  await $(FilledButton).first.tap();
  final signUpButton = $(find.widgetWithText(FilledButton, 'はじめる'));
  await signUpButton.waitUntilVisible(timeout: _timeout);
  await signUpButton.tap();
}
