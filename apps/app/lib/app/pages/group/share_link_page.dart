import 'dart:async';

import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/group/components/join_group_result_view.dart';
import 'package:flutter_app/app/routes/src/providers/pending_route_provider.dart';
import 'package:flutter_app/app/routes/src/routes_data.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/common.dart';
import 'package:packages_application/group.dart';
import 'package:packages_core/util.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/group.dart';

/// 参加に失敗した場合の表示内容
typedef _Failure = ({
  ShareLinkId shareLinkId,
  JoinGroupResult result,
  GroupId? groupId,
});

class ShareLinkPage extends HookConsumerWidget {
  const ShareLinkPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shareLinkId = ref.watch(ShareLinkPageProviders.idProvider);
    // 同じ画面のまま別の招待が開かれることがあるため、最新のIDを保持する
    final latestId = useRef(shareLinkId)..value = shareLinkId;
    final processingId = useRef<ShareLinkId?>(null);
    final failure = useState<_Failure?>(null);

    Future<void> join({bool opened = false}) => _join(
      context,
      ref,
      opened: opened,
      latestId: latestId,
      processingId: processingId,
      failure: failure,
    );

    // 画面描画と同時に参加用の処理を呼び出す
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          unawaited(join(opened: true));
        }
      });
      return null;
    }, [shareLinkId]);

    // 結果の表示中に同じ招待が開かれた場合は、もう一度処理する
    ref.listen(reactiveDeepLinkProvider, (_, next) {
      final uri = next.value?.uri;
      if (uri == null ||
          resolvePendingLocation(uri) !=
              ShareLinkRouteData(latestId.value.value).location) {
        return;
      }
      // ほかの受け取り側が遷移先を保持し終えてから処理する
      scheduleMicrotask(() {
        if (context.mounted) {
          unawaited(join(opened: true));
        }
      });
    });

    final current = failure.value;
    final groupId = current?.groupId;

    return Scaffold(
      body: current == null || current.shareLinkId != shareLinkId
          ? const Center(child: ExpressiveLoadingIndicator())
          : JoinGroupResultView(
              result: current.result,
              onOpenGroup: groupId == null
                  ? null
                  : () => GroupRouteData(groupId.value).go(context),
              onShowGroups: () => const GroupsRouteData().go(context),
              onRetry: () => unawaited(join()),
            ),
    );
  }

  Future<void> _join(
    BuildContext context,
    WidgetRef ref, {
    required ObjectRef<ShareLinkId> latestId,
    required ObjectRef<ShareLinkId?> processingId,
    required ValueNotifier<_Failure?> failure,
    // 招待を開いた操作かどうか(再試行は含まない)
    required bool opened,
  }) async {
    final shareLinkId = latestId.value;
    final location = ShareLinkRouteData(shareLinkId.value).location;
    final pending = ref.read(pendingRouteProvider.notifier);
    if (opened) {
      pending.countOpen(location);
    }
    // この招待の処理を始めるので、保持している遷移先は消す
    pending.consume(location);

    // 連打などで重ねて処理しないよう、awaitより先に印を付ける
    if (processingId.value == shareLinkId) {
      return;
    }
    processingId.value = shareLinkId;
    failure.value = null;

    bool isCurrent() => context.mounted && latestId.value == shareLinkId;

    final usecase = ref.read(groupUsecaseProvider);
    try {
      await usecase.joinGroup(shareLinkId: shareLinkId);

      if (context.mounted && isCurrent()) {
        // ダイアログを表示
        final messages = i18n.group.shareLinkPage.joinedGroupDialog;
        await showOkAlertDialog(
          context: context,
          title: messages.title,
          message: messages.message,
        );
      }
      // 別の招待に切り替わった場合は、そちらの結果に任せる
      if (context.mounted && isCurrent()) {
        const GroupsRouteData().go(context);
      }
    } on Object catch (e, stackTrace) {
      // 失敗の理由が何であっても、読み込み中のままにしない
      logger.w('join group failed', error: e, stackTrace: stackTrace);
      final result = JoinGroupResult.from(e);
      final groupId = result == JoinGroupResult.joined
          ? await usecase.findJoinedGroupId(shareLinkId: shareLinkId)
          : null;
      if (isCurrent()) {
        failure.value = (
          shareLinkId: shareLinkId,
          result: result,
          groupId: groupId,
        );
      }
    } finally {
      if (processingId.value == shareLinkId) {
        processingId.value = null;
      }
    }
  }
}
