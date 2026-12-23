import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/importer.dart';
import 'package:flutter_app/app/routes/src/providers/pending_route_provider.dart';
import 'package:flutter_app/app/routes/src/review_prompt_listener.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/common.dart';
import 'package:packages_application/share.dart';
import 'package:packages_domain/common.dart';

void main() {
  late _FakeReviewUsecase usecase;
  late GoRouter router;
  late ProviderContainer container;

  Future<void> start(
    WidgetTester tester, {
    IncomingShareState shares = const IncomingShareState(),
  }) async {
    usecase = _FakeReviewUsecase();
    Widget page(BuildContext _, GoRouterState _) => const Scaffold();
    router = GoRouter(
      initialLocation: '/items',
      routes: [
        ShellRoute(
          builder: (_, _, child) => child,
          routes: [
            GoRoute(
              path: '/items',
              builder: page,
              routes: [
                GoRoute(
                  path: 'item/:itemId',
                  builder: page,
                  routes: [GoRoute(path: 'edit', builder: page)],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    container = ProviderContainer(
      overrides: [
        goRouterProvider.overrideWithValue(router),
        reviewUsecaseProvider.overrideWithValue(usecase),
        incomingSharesProvider.overrideWithBuild((_, _) => shares),
        analyticsServiceProvider.overrideWith(
          (ref) => throw UnimplementedError(),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) => ReviewPromptListener(child: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  BuildContext screen(WidgetTester tester) =>
      tester.element(find.byType(Scaffold).last);

  Future<void> succeed(WidgetTester tester) async {
    container.read(reviewSignalProvider.notifier).emit();
    await tester.pump();
    await tester.pump(reviewPromptDelay);
  }

  testWidgets('does not ask at launch', (tester) async {
    await start(tester);
    await tester.pump(const Duration(minutes: 1));

    expect(usecase.launches, 1);
    expect(usecase.requests, 0);
  });

  for (final location in ['/items', '/items/item/a']) {
    testWidgets('asks two seconds after a success on $location', (
      tester,
    ) async {
      await start(tester);
      router.go(location);
      await tester.pumpAndSettle();

      container.read(reviewSignalProvider.notifier).emit();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1999));
      expect(usecase.requests, 0);
      await tester.pump(const Duration(milliseconds: 1));

      expect(usecase.requests, 1);
    });
  }

  final interruptions = <String, void Function(WidgetTester)>{
    'on the edit screen': (_) => router.go('/items/item/a/edit'),
    'with a dialog': (tester) => unawaited(
      showDialog<void>(
        context: screen(tester),
        builder: (_) => const AlertDialog(),
      ),
    ),
    'with a dialog on the nested navigator': (tester) => unawaited(
      showDialog<void>(
        context: screen(tester),
        useRootNavigator: false,
        builder: (_) => const AlertDialog(),
      ),
    ),
    'with a bottom sheet': (tester) => unawaited(
      showModalBottomSheet<void>(
        context: screen(tester),
        builder: (_) => const SizedBox(height: 100),
      ),
    ),
    'with the keyboard': (tester) {
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
    },
    'while loading': (_) => container.read(loadingProvider.notifier).show(),
    'with a pending invite': (_) => container
        .read(pendingRouteProvider.notifier)
        .hold(Uri.parse('/share_link/invite')),
    'in the background': (tester) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
    },
  };

  for (final MapEntry(key: name, value: interrupt) in interruptions.entries) {
    testWidgets('does not ask $name', (tester) async {
      await start(tester);
      interrupt(tester);
      await tester.pump(const Duration(seconds: 1));

      await succeed(tester);

      expect(usecase.requests, 0);
    });
  }

  final held = IncomingShare(
    id: IncomingShareId('held'),
    receivedAt: DateTime(2026, 12, 23),
    source: IncomingShareSource.androidSend,
    url: Uri.parse('https://example.com/held'),
  );
  for (final (name, shares) in [
    ('waiting', IncomingShareState(pending: held)),
    ('unsaved', IncomingShareState(draft: held)),
  ]) {
    testWidgets('does not ask with a share $name', (tester) async {
      await start(tester, shares: shares);

      await succeed(tester);

      expect(usecase.requests, 0);
    });
  }

  test('the contact link also asks for feedback', () async {
    for (final (locale, label) in [
      ('ja', 'ご意見・お問い合わせ'),
      ('en', 'Feedback & contact'),
    ]) {
      await LocaleSettings.setLocaleRaw(locale);

      expect(i18n.settings.settingsPage.help.contactUs, label);
    }
    await LocaleSettings.setLocaleRaw('ja');
  });
}

class _FakeReviewUsecase implements ReviewUsecase {
  int launches = 0;
  int requests = 0;

  @override
  Future<void> recordLaunch() async => launches++;

  @override
  Future<void> requestIfEligible() async => requests++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
