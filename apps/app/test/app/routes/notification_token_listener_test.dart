import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/src/notification_token_listener.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/notification.dart';

void main() {
  testWidgets('retries the release on launch and on resume', (tester) async {
    final usecase = _FakeUsecase();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationTokenUsecaseProvider.overrideWithValue(usecase),
        ],
        child: const NotificationTokenListener(child: SizedBox.shrink()),
      ),
    );
    expect(usecase.retries, 1);

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(usecase.retries, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(usecase.retries, 2);
  });
}

class _FakeUsecase extends Fake implements NotificationTokenUsecase {
  int retries = 0;

  @override
  Future<void> retryRelease() async => retries++;
}
