import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:nested/nested.dart';
import 'package:packages_application/notification.dart';

/// 起動時と前面復帰時に、ログアウトで終わらなかった通知トークンの無効化をやり直す
class NotificationTokenListener extends SingleChildStatelessWidget {
  const NotificationTokenListener({super.key, super.child});

  @override
  Widget buildWithChild(BuildContext context, Widget? child) => HookConsumer(
    builder: (context, ref, _) {
      void retry() => unawaited(
        ref.read(notificationTokenUsecaseProvider).retryRelease(),
      );

      useEffect(() {
        retry();
        return null;
      }, const []);
      useOnAppLifecycleStateChange((_, current) {
        if (current == AppLifecycleState.resumed) {
          retry();
        }
      });

      return child ?? const SizedBox.shrink();
    },
  );
}
