import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_app/app/pages/settings/settings_page.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../test_utils/src/incoming_share_app.dart';

void main() {
  setUp(() => LocaleSettings.setLocaleRaw('ja'));

  testWidgets('refreshes the notification permission on resume', (
    tester,
  ) async {
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    var status = PermissionStatus.denied;
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, (_) async => status.index);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final app = await ShareApp.start(tester);
    await app.router.go('/settings');
    bool isOn() => tester
        .widget<Switch>(
          find.descendant(
            of: find.byType(SettingsPage),
            matching: find.byType(Switch),
          ),
        )
        .value;
    expect(isOn(), isFalse);

    // 端末の設定で許可して戻る
    status = PermissionStatus.granted;
    await app.resume();

    expect(isOn(), isTrue);
  });
}
