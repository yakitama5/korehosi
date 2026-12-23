import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/src/providers/pending_route_provider.dart';
import 'package:flutter_app/app/routes/src/routes_data.dart';
import 'package:go_router/go_router.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_core/util.dart';
import 'package:packages_domain/item.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'router_notifier_provider.g.dart';

@riverpod
class RouterNotifier extends _$RouterNotifier implements Listenable {
  VoidCallback? routerListener;

  List<RouteBase> get routes => $appRoutes;

  @override
  Future<void> build() async {
    // GoRouter に認証状態の変化を通知し、redirect を再評価する。
    // RouterNotifier 自身の state は認証状態に依存しないため、listenSelf では
    // サインイン/サインアウトを検知できない。
    ref
      ..listen(authStatusProvider, (previous, next) {
        // 保持した遷移先は、サインアウトや別の利用者に引き継がない
        final previousId = previous?.value?.userId;
        if (previousId != null &&
            next.hasValue &&
            next.value?.userId != previousId) {
          ref.read(pendingRouteProvider.notifier).clear();
        }
        routerListener?.call();
      })
      ..listen(authUserProvider, (_, _) => routerListener?.call());
  }

  Future<String?> redirect(
    BuildContext context,
    GoRouterState routeState,
  ) async {
    // 招待を直接開いた場合に、認証の確認前に画面を表示しないよう準備を待つ
    if (state.isLoading && resolvePendingLocation(routeState.uri) != null) {
      await future;
    }
    if (state.isLoading || state.hasError) {
      return null;
    }
    final location = routeState.fullPath ?? '';
    final isSplash = location == const RootRouteData().location;
    final isNotAuthLocations =
        location.startsWith(const AccountLinkRouteData().location) ||
        location.startsWith(const OnboardFormRouteData().location) ||
        location.startsWith(const OnboardStartRouteData().location);

    // 認証判定
    final authUser = await ref.watch(authStatusProvider.future);
    if (authUser == null && (isSplash || !isNotAuthLocations)) {
      // オンボーディングへ
      ref.read(pendingRouteProvider.notifier).holdRedirected(routeState.uri);
      return const OnboardStartRouteData().location;
    }

    // ユーザー登録判定
    if (authUser != null) {
      final user = await ref.watch(authUserProvider.future);
      if (user == null &&
          !location.startsWith(const AccountRouteData().location)) {
        ref.read(pendingRouteProvider.notifier).holdRedirected(routeState.uri);
        return const OnboardFormRouteData().location;
      } else if (isSplash || isNotAuthLocations) {
        // 保持した遷移先は並行する redirect でも失わないよう、ここでは消さない。
        // 利用する画面が消す。
        return ref.read(pendingRouteProvider) ??
            const ItemsRouteData().location;
      }
    }

    // ほしいもの画面場合、パス指定されている項目IDが現在のグループ情報に存在するかを判定
    if (routeState.pathParameters.containsKey('itemId')) {
      final itemId = routeState.pathParameters['itemId']!;
      final exists = await ref.watch(
        itemProvider(
          itemId: ItemId(itemId),
        ).selectAsync((data) => data != null),
      );

      // 存在しなければ一覧にリダイレクト
      if (!exists) {
        logger.d('Redirect Items (Not exists item)');
        return const ItemsRouteData().location;
      }
    }

    return null;
  }

  @override
  void addListener(VoidCallback listener) {
    routerListener = listener;
  }

  @override
  void removeListener(VoidCallback listener) {
    routerListener = null;
  }
}
