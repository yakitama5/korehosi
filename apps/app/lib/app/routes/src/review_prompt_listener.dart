import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/src/providers/current_route_provider.dart';
import 'package:flutter_app/app/routes/src/providers/go_router_provider.dart';
import 'package:flutter_app/app/routes/src/providers/pending_route_provider.dart';
import 'package:flutter_app/app/routes/src/routes_data.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:nested/nested.dart';
import 'package:packages_application/common.dart';
import 'package:packages_application/share.dart';

/// 成功の合図から依頼を検討するまでの時間
const reviewPromptDelay = Duration(seconds: 2);

/// 操作の区切りで、ストアのレビュー依頼を検討する
///
/// 条件を満たさない場合は何もせず、次の成功まで待つ。
class ReviewPromptListener extends SingleChildStatelessWidget {
  const ReviewPromptListener({super.key, super.child});

  @override
  Widget buildWithChild(BuildContext context, Widget? child) => HookConsumer(
    builder: (context, ref, _) {
      final timer = useRef<Timer?>(null);
      useEffect(() {
        unawaited(ref.read(reviewUsecaseProvider).recordLaunch());
        return () => timer.value?.cancel();
      }, const []);

      // ローディング表示の状態を、確認するときまで保つ
      ref
        ..listen(loadingProvider, (_, _) {})
        ..listen(reviewSignalProvider, (_, _) {
          timer.value?.cancel();
          timer.value = Timer(reviewPromptDelay, () {
            if (context.mounted && _isCalm(context, ref)) {
              unawaited(ref.read(reviewUsecaseProvider).requestIfEligible());
            }
          });
        });

      return child ?? const SizedBox.shrink();
    },
  );

  /// 利用者の操作を妨げない状態か
  bool _isCalm(BuildContext context, WidgetRef ref) {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      return false;
    }
    if (MediaQuery.viewInsetsOf(context).bottom > 0 ||
        ref.read(loadingProvider) ||
        ref.read(pendingRouteProvider) != null ||
        _hasHeldShare(ref)) {
      return false;
    }

    final router = ref.read(goRouterProvider);
    final template = currentRouteOf(router).screen.template;
    final onItems =
        template == const ItemsRouteData().location ||
        template == '${const ItemsRouteData().location}/item/:itemId';
    return onItems && !_hasPopup(router.routerDelegate.navigatorKey);
  }

  /// 作成を終えていない共有があるか
  bool _hasHeldShare(WidgetRef ref) {
    final shares = ref.read(incomingSharesProvider);
    return shares.pending != null || shares.draft != null;
  }

  /// ダイアログ・シート・メニューを、入れ子のNavigatorも含めて探す
  bool _hasPopup(GlobalKey<NavigatorState> rootKey) {
    var found = false;
    void visit(Element element) {
      if (found) {
        return;
      }
      if (element is StatefulElement && element.state is NavigatorState) {
        // `popUntil`が`true`を返すと何も閉じず、一番上のrouteだけが分かる
        (element.state as NavigatorState).popUntil((route) {
          found = found || route is PopupRoute;
          return true;
        });
      }
      element.visitChildren(visit);
    }

    final rootContext = rootKey.currentContext;
    if (rootContext != null) {
      visit(rootContext as Element);
    }
    return found;
  }
}
