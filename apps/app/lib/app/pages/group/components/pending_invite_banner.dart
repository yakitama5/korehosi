import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/src/providers/pending_route_provider.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_designsystem/i18n.dart';

/// 招待リンクを保持している間だけ、登録後に参加することを知らせる
class PendingInviteBanner extends ConsumerWidget {
  const PendingInviteBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(pendingRouteProvider) == null) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          children: [
            Text(i18n.group.shareLinkPage.pendingInvite),
            TextButton(
              onPressed: () => ref.read(pendingRouteProvider.notifier).clear(),
              child: Text(commonI18n.common.cancel),
            ),
          ],
        ),
      ),
    );
  }
}
