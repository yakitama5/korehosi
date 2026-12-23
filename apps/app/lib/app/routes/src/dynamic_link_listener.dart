import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/src/providers/go_router_provider.dart';
import 'package:flutter_app/app/routes/src/providers/pending_route_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:nested/nested.dart';
import 'package:packages_application/common.dart';

/// DynamicLinkによる遷移を検知(起動中の押下を検知)
class DynamicLinkListener extends SingleChildStatelessWidget {
  const DynamicLinkListener({super.key, super.child});

  @override
  Widget buildWithChild(BuildContext context, Widget? child) {
    return Consumer(
      builder: (_, ref, _) {
        // DynamicLinksのイベント判定
        ref.listen(reactiveDeepLinkProvider, (previous, next) {
          // Web版は対応していない
          // URLがなければスルー
          if (kIsWeb || !next.hasValue) {
            return;
          }

          final uri = next.value?.uri;
          final location = uri == null ? null : resolvePendingLocation(uri);
          if (uri == null || location == null) {
            return;
          }

          // 認証の確認中は遷移が破棄されることがあるため、先に保持する
          ref.read(pendingRouteProvider.notifier).hold(uri);

          // GoRouterの定義よりも上位階層のため、Providerから遷移先を指定する
          ref.read(goRouterProvider).go(location);
        });

        return child ?? const SizedBox.shrink();
      },
    );
  }
}
