import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:nested/nested.dart';
import 'package:packages_domain/common.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'go_router_provider.dart';

part 'current_route_provider.g.dart';

/// 表示中の画面
///
/// `uri`は同じ画面の別のデータへの移動を数えるための比較にだけ使い、
/// 外へは送らない。
typedef RouteSnapshot = ({AnalyticsScreen screen, Uri uri});

/// 表示中のrouteを、IDを含まないテンプレートで表す
RouteSnapshot currentRouteOf(GoRouter router) =>
    routeSnapshotOf(router.routerDelegate.currentConfiguration);

RouteSnapshot routeSnapshotOf(RouteMatchList config) {
  if (config.isError || config.matches.isEmpty) {
    return (screen: AnalyticsScreen.unknown, uri: config.uri);
  }
  // `push`で開いた画面は`fullPath`に含まれないため、末尾を確認する
  final last = config.last;
  final matches = last is ImperativeRouteMatch ? last.matches : config;
  return (
    screen: AnalyticsScreen.fromTemplate(matches.fullPath),
    uri: matches.uri,
  );
}

@riverpod
class CurrentRoute extends _$CurrentRoute {
  @override
  RouteSnapshot build() {
    final router = ref.watch(goRouterProvider);
    void listener() {
      ref.invalidateSelf();
    }

    router.routerDelegate.addListener(listener);
    ref.onDispose(() {
      router.routerDelegate.removeListener(listener);
    });

    return currentRouteOf(router);
  }
}

class RouteObserverContainer extends SingleChildStatelessWidget {
  const RouteObserverContainer({super.key, super.child});

  @override
  Widget buildWithChild(BuildContext context, Widget? child) {
    return Consumer(
      builder: (_, ref, _) {
        // 現在のパスを検知し続ける
        ref.listen(currentRouteProvider, (_, route) {
          // FirebaseAnalyticsに反映
          unawaited(_send(ref, route.screen));
        });

        return child ?? const SizedBox.shrink();
      },
    );
  }

  Future<void> _send(WidgetRef ref, AnalyticsScreen screen) async {
    try {
      await ref.read(analyticsServiceProvider).screenView(screen);
    } on Object catch (_) {
      // 計測の失敗で画面の操作を妨げない
    }
  }
}
