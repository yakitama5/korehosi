import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/src/providers/pending_route_provider.dart';
import 'package:flutter_app/app/routes/src/routes_data.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/group.dart';

class ShareLinkPage extends HookConsumerWidget with PresentationMixin {
  const ShareLinkPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shareLinkId = ref.watch(ShareLinkPageProviders.idProvider);
    // 同じ画面のまま別の招待が開かれることがあるため、最新のIDを保持する
    final latestId = useRef(shareLinkId)..value = shareLinkId;

    // 画面描画と同時に参加用の処理を呼び出す
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          _join(context, ref, shareLinkId, latestId);
        }
      });
      return null;
    }, [shareLinkId]);

    // 画面としてはずっとぐるぐる回るだけ
    return const Scaffold(
      body: Center(child: ExpressiveLoadingIndicator()),
    );
  }

  Future<void> _join(
    BuildContext context,
    WidgetRef ref,
    ShareLinkId shareLinkId,
    ObjectRef<ShareLinkId> latestId,
  ) async {
    // この招待の処理を始めるので、保持している遷移先は消す
    ref.read(pendingRouteProvider.notifier).clear();

    bool isCurrent() => context.mounted && latestId.value == shareLinkId;

    await execute(
      action: () async {
        // 画面描画時にグループへの参加を行う
        await ref
            .read(groupUsecaseProvider)
            .joinGroup(shareLinkId: shareLinkId);

        if (context.mounted && isCurrent()) {
          // ダイアログを表示
          final messages = i18n.group.shareLinkPage.joinedGroupDialog;
          await showOkAlertDialog(
            context: context,
            title: messages.title,
            message: messages.message,
          );
        }
      },
    );

    // 結果がどうであれ、グループ一覧に飛ばす
    // 別の招待に切り替わった場合は、そちらの結果に任せる
    if (context.mounted && isCurrent()) {
      const GroupsRouteData().go(context);
    }
  }
}
