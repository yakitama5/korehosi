import 'dart:async';

import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart';
import 'package:nested/nested.dart';
import 'package:packages_application/common.dart';
import 'package:packages_core/util.dart';
import 'package:packages_designsystem/i18n/strings.g.dart';
import 'package:packages_designsystem/src/components/src/dialogs.dart';
import 'package:packages_designsystem/src/keys/root_navigator_key.dart';
import 'package:packages_domain/common.dart';
import 'package:store_redirect/store_redirect.dart';

/// アプリの更新が必要・可能な時に、画面によらず案内を表示する
///
/// [rootNavigatorKey]を設定したNavigatorの上に表示する。
class AppUpdateListener extends SingleChildStatelessWidget {
  const AppUpdateListener({super.key, super.child});

  @override
  Widget buildWithChild(BuildContext context, Widget? child) {
    final content = child ?? const SizedBox.shrink();

    // Webはストアから更新できないため、案内しない
    return kIsWeb ? content : _AppUpdateHost(child: content);
  }
}

/// 取得し直している間は、直前の判定を保つ
final ProviderListenable<AppUpdateStatus?> _statusProvider =
    appUpdateStatusProvider.select((status) => status.value);

class _AppUpdateHost extends ConsumerStatefulWidget {
  const _AppUpdateHost({required this.child});

  final Widget child;

  @override
  ConsumerState<_AppUpdateHost> createState() => _AppUpdateHostState();
}

class _AppUpdateHostState extends ConsumerState<_AppUpdateHost> {
  bool _isRequiredShown = false;
  bool _isPossibleShown = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(_statusProvider, fireImmediately: true, (_, status) {
      switch (status) {
        case AppUpdateStatus.updateRequired:
          unawaited(_showRequired());
        case AppUpdateStatus.updatePossible:
          unawaited(_showPossible());
        case AppUpdateStatus.usingLatest:
        case null:
        // do nothing
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;

  Future<void> _showRequired() async {
    if (_isRequiredShown) {
      return;
    }
    _isRequiredShown = true;
    // 画面側の戻る処理などで閉じられても、必須の間は表示し直す
    while (true) {
      final navigatorContext = await _waitNavigator(
        AppUpdateStatus.updateRequired,
      );
      if (navigatorContext == null || !navigatorContext.mounted) {
        break;
      }
      await showAdaptiveDialog<void>(
        context: navigatorContext,
        barrierDismissible: false,
        builder: (_) => const _UpdateRequiredDialog(),
      );
    }
    _isRequiredShown = false;
  }

  Future<void> _showPossible() async {
    if (_isPossibleShown) {
      return;
    }
    _isPossibleShown = true;
    final navigatorContext = await _waitNavigator(
      AppUpdateStatus.updatePossible,
    );
    if (navigatorContext != null && navigatorContext.mounted) {
      final result = await showOkCancelAlertDialog(
        context: navigatorContext,
        message: i18n.designsystem.appUpdate.updatePossible.message,
        okLabel: i18n.designsystem.appUpdate.navigateStore,
      );
      if (result == OkCancelResult.ok && mounted) {
        unawaited(_navigateToStore(ref));
      }
    }
    _isPossibleShown = false;
  }

  /// Navigatorの準備を待つ。待つ間に[status]でなくなった場合は`null`を返す
  Future<BuildContext?> _waitNavigator(AppUpdateStatus status) async {
    while (mounted && ref.read(_statusProvider) == status) {
      final navigatorContext = rootNavigatorKey.currentContext;
      if (navigatorContext != null) {
        return navigatorContext;
      }
      // 起動直後は、ルーターがまだNavigatorを組み立てていない
      await WidgetsBinding.instance.endOfFrame;
    }
    return null;
  }
}

/// 更新が必須の間、閉じられないダイアログ
class _UpdateRequiredDialog extends ConsumerWidget {
  const _UpdateRequiredDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 必須でなくなった場合は、再起動しなくても使えるように閉じる
    ref.listen(_statusProvider, (_, status) {
      final route = ModalRoute.of(context);
      if (status != AppUpdateStatus.updateRequired &&
          route != null &&
          route.isActive) {
        Navigator.of(context).removeRoute(route);
      }
    });

    return PersistentDialog(
      message: i18n.designsystem.appUpdate.forceUpdate.message,
      okLabel: i18n.designsystem.appUpdate.navigateStore,
      onOk: () => _navigateToStore(ref),
    );
  }
}

/// ストアページへ遷移する.
///
/// 開けない場合は、手動で更新するように案内する
Future<void> _navigateToStore(WidgetRef ref) async {
  try {
    await StoreRedirect.redirect(
      androidAppId: ref.read(appBuildConfigProvider).packageName,
      // iOSはBundle IDではなく、App StoreのIDで開く
      iOSAppId: appleStoreConfig.appStoreId,
    );
  } on PlatformException catch (e, stackTrace) {
    logger.w('open store failed', error: e, stackTrace: stackTrace);
    final navigatorContext = rootNavigatorKey.currentContext;
    if (navigatorContext == null || !navigatorContext.mounted) {
      return;
    }
    // 必須の更新案内より上に表示するため、SnackBarではなくダイアログにする
    await showOkAlertDialog(
      context: navigatorContext,
      message: i18n.designsystem.appUpdate.storeOpenFailed,
    );
  }
}
