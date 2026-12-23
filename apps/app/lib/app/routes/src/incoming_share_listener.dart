import 'dart:async';

import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/incoming_share_dialogs.dart';
import 'package:flutter_app/app/pages/item/components/item_transfer_group_bottom_sheet.dart';
import 'package:flutter_app/app/routes/src/incoming_share_step.dart';
import 'package:flutter_app/app/routes/src/providers/go_router_provider.dart';
import 'package:flutter_app/app/routes/src/providers/pending_route_provider.dart';
import 'package:flutter_app/app/routes/src/routes_data.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:nested/nested.dart';
import 'package:packages_application/group.dart';
import 'package:packages_application/share.dart';
import 'package:packages_application/user.dart';
import 'package:packages_core/util.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';

/// 他アプリから共有されたURLを取り込み、作成フォームを開く
class IncomingShareListener extends SingleChildStatelessWidget {
  const IncomingShareListener({super.key, super.child});

  @override
  Widget buildWithChild(BuildContext context, Widget? child) =>
      _IncomingShareHost(child: child ?? const SizedBox.shrink());
}

class _IncomingShareHost extends ConsumerStatefulWidget {
  const _IncomingShareHost({required this.child});

  final Widget child;

  @override
  ConsumerState<_IncomingShareHost> createState() => _IncomingShareHostState();
}

class _IncomingShareHostState extends ConsumerState<_IncomingShareHost>
    with WidgetsBindingObserver {
  StreamSubscription<void>? _arrivals;
  GoRouter? _router;

  /// 起動後の取り込みが終わったか
  bool _synced = false;

  /// 画面の判断やダイアログの表示中
  bool _running = false;
  bool _scheduled = false;

  /// 表示中に状況が変わったため、閉じた後に改めて判断する
  bool _rerun = false;

  /// 保持している下書きを、起動・前面復帰ごとに1回だけ尋ねる
  bool _resumeDue = true;

  /// 「あとで続ける」を選んだ受信。前面復帰まで開かない
  IncomingShareId? _deferred;

  /// 作成フォームを開いた受信
  IncomingShareId? _opened;

  /// 編集中の案内を表示した受信
  IncomingShareId? _notified;

  /// グループがない案内を表示した受信
  IncomingShareId? _noGroup;

  /// URLがない案内を、表示できる画面になるまで持つ
  bool _noUrl = false;
  SharedImageFailure? _imageFailure;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _arrivals = ref
        .read(incomingShareReceiverProvider)
        .arrivals
        .listen((_) => unawaited(_sync()));
    ref
      ..listenManual(authStatusProvider, (previous, next) {
        // ログアウト操作を経ずに認証が切れた場合も、別の利用者に引き継がない。
        // 未ログイン中に受けた共有は残す。
        final previousId = previous?.value?.userId;
        if (previousId != null &&
            next.hasValue &&
            next.value?.userId != previousId) {
          unawaited(ref.read(incomingSharesProvider.notifier).clearAll());
        }
        _schedule();
      })
      ..listenManual(authUserProvider, (_, _) => _schedule())
      ..listenManual(pendingRouteProvider, (_, _) => _schedule())
      ..listenManual(shownIncomingShareProvider, (_, _) => _schedule())
      ..listenManual(goRouterProvider, (_, router) {
        _router?.routerDelegate.removeListener(_schedule);
        _router = router..routerDelegate.addListener(_schedule);
      }, fireImmediately: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_sync()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router?.routerDelegate.removeListener(_schedule);
    unawaited(_arrivals?.cancel());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      return;
    }
    _resumeDue = true;
    _deferred = null;
    if (ref.read(shownIncomingShareProvider) == null) {
      _opened = null;
    }
    unawaited(_sync());
  }

  @override
  Widget build(BuildContext context) => widget.child;

  Future<void> _sync() async {
    if (!mounted) {
      return;
    }
    final receipts = await ref.read(incomingSharesProvider.notifier).sync();
    if (!mounted) {
      return;
    }
    _noUrl =
        _noUrl ||
        receipts.any(
          (receipt) =>
              receipt.imageFailure == null &&
              (receipt.outcome == IncomingShareOutcome.noUrl ||
                  receipt.outcome == IncomingShareOutcome.invalid),
        );
    _imageFailure =
        receipts.map((receipt) => receipt.imageFailure).nonNulls.lastOrNull ??
        _imageFailure;
    _synced = true;
    _schedule();
  }

  /// 画面の切り替えが終わってから判断する
  void _schedule() {
    if (_scheduled || !mounted) {
      return;
    }
    _scheduled = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _scheduled = false;
        unawaited(_evaluate());
      })
      ..ensureVisualUpdate();
  }

  bool get _ready =>
      ref.read(authStatusProvider).value != null &&
      ref.read(authUserProvider).value != null;

  /// 未ログイン・未登録で受信を持っていたことを記録する
  ///
  /// 起動直後の読み込み中は数えない。
  void _noteWaitingForAuth() {
    final pending = ref.read(incomingSharesProvider).pending;
    if (pending == null) {
      return;
    }
    final auth = ref.read(authStatusProvider);
    final user = ref.read(authUserProvider);
    final signedOut = auth.hasValue && auth.value == null;
    final unregistered =
        auth.value != null &&
        user.hasValue &&
        !user.isLoading &&
        user.value == null;
    if (signedOut || unregistered) {
      ref
          .read(incomingSharesProvider.notifier)
          .noteWaited(pending.id, ShareAuthPath.afterAuth);
    }
  }

  IncomingShareStep _decide() {
    final state = ref.read(incomingSharesProvider);
    final shown = ref.read(shownIncomingShareProvider);
    final pending = state.pending;
    if (state.draft == null || state.draft?.id == shown) {
      _resumeDue = false;
    }
    final openable =
        pending != null && pending.id != _deferred && pending.id != _opened;
    return decideShareStep(
      ready: _ready,
      invitePending: ref.read(pendingRouteProvider) != null,
      route: _router?.routerDelegate.currentConfiguration.fullPath,
      formShown: shown != null,
      hasPending: openable,
      // 未処理の受信があれば、下書きより優先する
      resumeDue: _resumeDue && pending == null,
    );
  }

  /// 起動直後は画面がまだないため、表示してから案内する
  void _showNoUrl() {
    final route = _router?.routerDelegate.currentConfiguration.fullPath;
    if (route == null || route.isEmpty) {
      return;
    }
    if (_noUrl) {
      _noUrl = false;
      SnackBarManager.showInfoSnackBar(i18n.item.incomingShare.noUrl);
    }
    final imageFailure = _imageFailure;
    if (imageFailure != null) {
      _imageFailure = null;
      final messages = i18n.item.incomingShare.image;
      SnackBarManager.showInfoSnackBar(switch (imageFailure) {
        SharedImageFailure.tooLarge => messages.tooLarge,
        SharedImageFailure.unsupported => messages.unsupported,
        SharedImageFailure.unreadable => messages.unreadable,
      });
    }
  }

  Future<void> _evaluate() async {
    if (mounted) {
      _showNoUrl();
    }
    if (!mounted || !_synced) {
      return;
    }
    if (_running) {
      _rerun = true;
      return;
    }
    _running = true;
    try {
      await ref.read(incomingSharesProvider.notifier).refresh();
      if (!mounted) {
        return;
      }
      _noteWaitingForAuth();
      switch (_decide()) {
        case IncomingShareStep.wait:
          break;
        case IncomingShareStep.notifyEditing:
          final id = ref.read(incomingSharesProvider).pending!.id;
          if (_notified != id) {
            _notified = id;
            SnackBarManager.showInfoSnackBar(
              i18n.item.incomingShare.openAfterEditing,
            );
          }
        case IncomingShareStep.openPending:
          await _open(ref.read(incomingSharesProvider).pending!.id);
        case IncomingShareStep.askResume:
          await _askResume(ref.read(incomingSharesProvider).draft!);
      }
    } on Exception catch (e) {
      // 例外の内容は記録しない。受信は残るため、後で開き直せる
      logger.w('Incoming share failed: ${e.runtimeType}');
    } finally {
      _running = false;
      // 要求があった場合だけ繰り返すため、判断し続けることはない
      if (_rerun) {
        _rerun = false;
        _schedule();
      }
    }
  }

  BuildContext? get _navigatorContext =>
      _router?.routerDelegate.navigatorKey.currentContext;

  Future<void> _askResume(IncomingShare draft) async {
    final context = _navigatorContext;
    if (context == null) {
      return;
    }
    _resumeDue = false;
    final action = await showShareResumeDialog(context, host: draft.url?.host);
    if (!mounted) {
      return;
    }
    // 表示中に前面へ戻っても、同じ確認を続けて出さない
    _resumeDue = false;
    switch (action) {
      case ShareResumeAction.resume:
        await _open(draft.id);
      case ShareResumeAction.discard:
        await ref.read(incomingSharesProvider.notifier).discard(draft.id);
      case ShareResumeAction.close || null:
        break;
    }
  }

  /// グループを決めて、作成フォームを開く
  Future<void> _open(IncomingShareId id) async {
    if (!await _selectGroup(id) || !mounted) {
      return;
    }
    // 待っている間に状況が変わった場合は、改めて判断する
    final state = await ref.read(incomingSharesProvider.notifier).refresh();
    final context = _navigatorContext;
    if (!mounted ||
        context == null ||
        !context.mounted ||
        !_ready ||
        ref.read(pendingRouteProvider) != null ||
        (state.pending?.id != id && state.draft?.id != id)) {
      _schedule();
      return;
    }
    _opened = id;
    ItemCreateRouteData($extra: id.value).go(context);
  }

  /// 追加するグループを現在のグループにする。開かない場合はfalse。
  Future<bool> _selectGroup(IncomingShareId id) async {
    final subscription = ref.listenManual(joinGroupsProvider.future, (_, _) {});
    final List<Group> groups;
    try {
      groups = await subscription.read() ?? const [];
    } finally {
      subscription.close();
    }
    final current = await ref.read(currentGroupProvider.future);
    final context = _navigatorContext;
    if (!mounted || context == null || !context.mounted) {
      return false;
    }

    if (groups.isEmpty) {
      if (_noGroup != id) {
        _noGroup = id;
        final messages = i18n.item.itemsPage.notSelectedGroupDialog;
        await showOkAlertDialog(
          context: context,
          title: messages.title,
          message: messages.message,
        );
      }
      return false;
    }

    final Group? group;
    if (groups.length == 1) {
      group = groups.single;
    } else {
      group = await ItemTransferGroupBottomSheet.show(
        context: context,
        groups: groups,
        title: i18n.item.incomingShare.selectGroup,
        selectedGroupId: current?.id,
      );
    }
    if (!mounted) {
      return false;
    }
    if (group == null) {
      await _leave(id);
      return false;
    }
    if (groups.length > 1) {
      ref
          .read(incomingSharesProvider.notifier)
          .noteWaited(id, ShareAuthPath.afterGroupSelect);
    }

    if (groups.firstWhereOrNull((e) => e.id == current?.id) == null ||
        group.id != current?.id) {
      await ref.read(currentGroupIdProvider.notifier).set(groupId: group.id);
      await ref.read(currentGroupProvider.future);
    }
    return true;
  }

  /// グループを選ばずに閉じた場合の扱い
  Future<void> _leave(IncomingShareId id) async {
    final context = _navigatorContext;
    final action = context == null || !context.mounted
        ? null
        : await showShareLeaveDialog(context, canReturn: false);
    if (!mounted) {
      return;
    }
    if (action == ShareLeaveAction.discard) {
      await ref.read(incomingSharesProvider.notifier).discard(id);
    } else {
      _deferred = id;
    }
  }
}
