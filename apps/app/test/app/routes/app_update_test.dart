import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/common.dart';
import 'package:packages_designsystem/keys.dart';
import 'package:version/version.dart';

import '../../test_utils/src/incoming_share_app.dart';

void main() {
  setUp(() => LocaleSettings.setLocaleRaw('ja'));

  final newer = Version(1, 1, 0);
  final required = find.textContaining('ご利用のバージョンは現在ご利用出来ません');
  final possible = find.textContaining('新しいバージョンが公開されています');

  List<MethodCall> recordRedirects(
    WidgetTester tester, {
    PlatformException? error,
  }) {
    const channel = MethodChannel('store_redirect');
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (error != null) {
          throw error;
        }
        return null;
      });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    return calls;
  }

  testWidgets('shows nothing with the latest version', (tester) async {
    await ShareApp.start(tester);

    expect(find.byType(AlertDialog), findsNothing);
  });

  for (final signedIn in [true, false]) {
    testWidgets('shows the required update at launch, signedIn: $signedIn', (
      tester,
    ) async {
      final app = await ShareApp.start(
        tester,
        signedIn: signedIn,
        prepare: (app) => app.versions.publish(forceUpdate: newer),
      );

      // 起動時の画面から移っても残る
      expect(app.location, signedIn ? '/items' : '/start');
      expect(required, findsOneWidget);
    });
  }

  testWidgets('keeps the required update until it is lifted', (tester) async {
    final redirects = recordRedirects(tester);
    final app = await ShareApp.start(tester);
    app.versions.publish(forceUpdate: newer);
    await app.settle();
    expect(required, findsOneWidget);

    // 枠外のタップ・戻る操作・ストアを開く操作では閉じない
    await tester.tapAt(const Offset(5, 5));
    await app.settle();
    expect(required, findsOneWidget);
    await app.router.back();
    expect(required, findsOneWidget);
    await app.tap('ストアを開く');
    expect(redirects.single.method, 'redirect');
    expect(redirects.single.arguments, {
      'android_id': 'test',
      'ios_id': appleStoreConfig.appStoreId,
    });
    expect(required, findsOneWidget);

    // 画面遷移・前面復帰・再配信で、消えたり重なったりしない
    await app.router.go('/settings');
    expect(required, findsOneWidget);
    await app.resume();
    expect(required, findsOneWidget);
    app.versions.publish(forceUpdate: Version(1, 2, 0));
    await app.settle();
    expect(required, findsOneWidget);

    // 画面側の処理で閉じられても表示し直す
    rootNavigatorKey.currentState!.pop();
    await app.settle();
    expect(required, findsOneWidget);

    app.versions.publish(forceUpdate: Version(1, 0, 0));
    await app.settle();
    expect(required, findsNothing);
    expect(app.location, '/settings');
  });

  testWidgets('shows the required update in English', (tester) async {
    await LocaleSettings.setLocaleRaw('en');
    await ShareApp.start(
      tester,
      prepare: (app) => app.versions.publish(forceUpdate: newer),
    );

    expect(
      find.text(
        'This version is no longer supported. '
        'Please update to the latest version from the store.',
      ),
      findsOneWidget,
    );
    expect(find.text('Open store'), findsOneWidget);
  });

  for (final isRequired in [true, false]) {
    testWidgets('guides when the store cannot open, required: $isRequired', (
      tester,
    ) async {
      recordRedirects(tester, error: PlatformException(code: 'ERROR'));
      final app = await ShareApp.start(
        tester,
        prepare: (app) => app.versions.publish(
          forceUpdate: isRequired ? newer : null,
          latest: newer,
        ),
      );

      await app.tap('ストアを開く');

      final guide = find.textContaining('手動で更新してください');
      expect(guide.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);

      await app.tap('OK');
      expect(guide, findsNothing);
      expect(required, isRequired ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('shows the possible update once', (tester) async {
    final redirects = recordRedirects(tester);
    final app = await ShareApp.start(
      tester,
      prepare: (app) => app.versions.publish(latest: newer),
    );
    expect(possible, findsOneWidget);

    await app.router.back();
    expect(possible, findsNothing);
    expect(redirects, isEmpty);

    await app.router.go('/settings');
    await app.resume();
    app.versions.publish(latest: Version(1, 2, 0));
    await app.settle();
    expect(possible, findsNothing);
  });

  testWidgets('opens the store from the possible update', (tester) async {
    final redirects = recordRedirects(tester);
    final app = await ShareApp.start(
      tester,
      prepare: (app) => app.versions.publish(latest: newer),
    );

    await app.tap('ストアを開く');

    expect(redirects, hasLength(1));
    expect(possible, findsNothing);
  });

  testWidgets('puts the required update over the possible one', (tester) async {
    final app = await ShareApp.start(
      tester,
      prepare: (app) => app.versions.publish(latest: newer),
    );
    app.versions.publish(forceUpdate: newer);
    await app.settle();

    expect(required.hitTestable(), findsOneWidget);
    expect(possible.hitTestable(), findsNothing);

    app.versions.publish(forceUpdate: Version(1, 0, 0));
    await app.settle();

    expect(required, findsNothing);
    expect(possible, findsOneWidget);
  });
}
