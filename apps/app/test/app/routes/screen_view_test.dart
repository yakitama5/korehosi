import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/importer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_domain/common.dart';

import '../../test_utils/src/recording_analytics_service.dart';

/// 親のpathをつないだ、全routeのテンプレート
Iterable<String> _templates(
  List<RouteBase> routes, [
  String parent = '',
]) sync* {
  for (final route in routes) {
    var path = parent;
    if (route is GoRoute) {
      path = route.path.startsWith('/') ? route.path : '$parent/${route.path}';
      yield path;
    }
    if (route is StatefulShellRoute) {
      for (final branch in route.branches) {
        yield* _templates(branch.routes, parent);
      }
    } else {
      yield* _templates(route.routes, path);
    }
  }
}

void main() {
  test('every route has a registered template', () {
    expect(_templates($appRoutes).toSet(), AnalyticsScreen.templates);
  });

  test('every route is reported without its parameters', () {
    final router = GoRouter(routes: $appRoutes);
    addTearDown(router.dispose);

    for (final template in AnalyticsScreen.templates) {
      final path = template.replaceAll(RegExp(':[A-Za-z]+'), 'SECRET-ID');
      final config = router.configuration.findMatch(
        Uri.parse('$path?index=1&q=SECRET-ID'),
      );

      expect(routeSnapshotOf(config).screen.template, template);
    }
  });

  testWidgets('sends the template of the shown screen', (tester) async {
    final analytics = RecordingAnalyticsService();
    Widget page(BuildContext _, GoRouterState _) => const SizedBox.shrink();
    final router = GoRouter(
      initialLocation: '/items',
      errorBuilder: page,
      // 実際のrouterと同じく、非同期のredirectの後に画面が決まる
      redirect: (_, _) => Future.value(),
      routes: [
        ShellRoute(
          builder: (_, _, child) => child,
          routes: [
            GoRoute(
              path: '/items',
              builder: page,
              routes: [GoRoute(path: 'item/:itemId', builder: page)],
            ),
            GoRoute(path: '/preview', builder: page),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          goRouterProvider.overrideWithValue(router),
          analyticsServiceProvider.overrideWithValue(analytics),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) => RouteObserverContainer(child: child),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> move(void Function() action) async {
      analytics.screens.clear();
      action();
      await tester.pumpAndSettle();
    }

    List<String> sent() => [for (final s in analytics.screens) s.template];
    const detail = '/items/item/:itemId';

    await move(() => router.go('/items/item/SECRET-ID-a'));
    expect(sent(), [detail]);
    // 別の欲しい物への移動も1回と数える
    await move(() => router.go('/items/item/SECRET-ID-b'));
    expect(sent(), [detail]);
    await move(() => router.go('/items'));
    expect(sent(), ['/items']);
    await move(() => unawaited(router.push('/items/item/SECRET-ID')));
    expect(sent(), [detail]);
    await move(router.pop);
    expect(sent(), ['/items']);
    await move(() => router.go('/preview?index=1&url=SECRET-ID'));
    expect(sent(), ['/preview']);
    await move(() => router.go('/unknown/SECRET-ID'));
    expect(sent(), ['unknown']);
  });
}
