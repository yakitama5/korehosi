import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/analyze/analyze_detail_page.dart';
import 'package:flutter_app/app/pages/analyze/analyze_page.dart';
import 'package:flutter_app/app/pages/group/group_page.dart';
import 'package:flutter_app/app/pages/group/groups_page.dart';
import 'package:flutter_app/app/pages/group/share_link_page.dart';
import 'package:flutter_app/app/pages/item/components/photo_viewer.dart';
import 'package:flutter_app/app/pages/item/item_edit_page.dart';
import 'package:flutter_app/app/pages/item/item_page.dart';
import 'package:flutter_app/app/pages/item/items_page.dart';
import 'package:flutter_app/app/pages/item/purchase_page.dart';
import 'package:flutter_app/app/pages/settings/account_link_page.dart';
import 'package:flutter_app/app/pages/settings/account_page.dart';
import 'package:flutter_app/app/pages/settings/settings_page.dart';
import 'package:flutter_app/app/pages/settings/settings_theme_color_page.dart';
import 'package:flutter_app/app/pages/settings/settings_theme_mode_page.dart';
import 'package:flutter_app/app/pages/settings/settings_ui_style_page.dart';
import 'package:flutter_app/app/pages/settings/wish_reminder_settings_page.dart';
import 'package:flutter_app/app/pages/user/license_page.dart';
import 'package:flutter_app/app/pages/user/onboard_page.dart';
import 'package:flutter_app/app/pages/user/profile_page.dart';
import 'package:flutter_app/app/pages/user/welcome_page.dart';
import 'package:flutter_app/app/routes/importer.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/share.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';

part 'analyze_branch.dart';
part 'item_branch.dart';
part 'routes_data.g.dart';
part 'settings_branch.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

@TypedShellRoute<BaseShellRouteData>(
  routes: [
    TypedGoRoute<RootRouteData>(path: RootRouteData.path),
    TypedGoRoute<OnboardStartRouteData>(
      path: OnboardStartRouteData.path,
      routes: [
        TypedGoRoute<AccountLinkRouteData>(path: AccountLinkRouteData.path),
      ],
    ),
    TypedGoRoute<ShareLinkRouteData>(path: ShareLinkRouteData.path),
    TypedGoRoute<PhotoPreviewRouteData>(path: PhotoPreviewRouteData.path),
    TypedGoRoute<OnboardFormRouteData>(path: OnboardFormRouteData.path),
    TypedStatefulShellRoute<BottomNavigatorShellRouteData>(
      branches: [itemBranch, analyzeBranch, settingsBranch],
    ),
  ],
)
class BaseShellRouteData extends ShellRouteData {
  static final GlobalKey<NavigatorState> $navigatorKey = _rootNavigatorKey;

  // ルート設定のために定義だけ
  @override
  Widget builder(BuildContext context, GoRouterState state, Widget navigator) =>
      // RouteObserverContainer(child: navigator);
      navigator;
}

class RootRouteData extends GoRouteData with $RootRouteData {
  const RootRouteData();

  static const path = '/';

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      // ぐるぐる回すだけ
      const Scaffold(body: Center(child: ExpressiveLoadingIndicator()));
}

final GlobalKey<NavigatorState> _shellNavigatorKey =
    GlobalKey<NavigatorState>();

class BottomNavigatorShellRouteData extends StatefulShellRouteData {
  const BottomNavigatorShellRouteData();

  static final GlobalKey<NavigatorState> $navigatorKey = _shellNavigatorKey;

  @override
  Widget builder(
    BuildContext context,
    GoRouterState state,
    StatefulNavigationShell navigationShell,
  ) {
    return NavigatorPage(navigationShell: navigationShell);
  }

  static const String $restorationScopeId = 'app_router';
}

class OnboardStartRouteData extends GoRouteData with $OnboardStartRouteData {
  const OnboardStartRouteData();

  static const path = '/start';

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const WelcomePage();
}

class AccountLinkRouteData extends GoRouteData with $AccountLinkRouteData {
  const AccountLinkRouteData();

  static const path = 'account_link';

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const AccountLinkPage();
}

class OnboardFormRouteData extends GoRouteData with $OnboardFormRouteData {
  const OnboardFormRouteData();

  static const path = '/onboard_form';

  @override
  Widget build(BuildContext context, GoRouterState state) => OnboardPage();
}

class ShareLinkRouteData extends GoRouteData with $ShareLinkRouteData {
  const ShareLinkRouteData(this.shareLinkId);

  static const path = '/share_link/:shareLinkId';

  final String shareLinkId;

  @override
  Widget build(BuildContext context, GoRouterState state) => ProviderScope(
    overrides: [
      ShareLinkPageProviders.idProvider.overrideWithValue(
        ShareLinkId(shareLinkId),
      ),
    ],
    child: const ShareLinkPage(),
  );
}

class PhotoPreviewRouteData extends GoRouteData with $PhotoPreviewRouteData {
  const PhotoPreviewRouteData({this.index, this.$extra});

  static const path = '/preview';

  final List<String>? $extra;
  final int? index;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return MaterialPage(
      child: PhotoViewer(
        imageUrls: $extra ?? [],
        initialIndex: index ?? 0,
        backgroundDecoration: const BoxDecoration(color: Colors.black),
      ),
      fullscreenDialog: true,
    );
  }
}
