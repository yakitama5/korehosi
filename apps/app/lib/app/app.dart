import 'package:flutter/material.dart';
import 'package:flutter_app/app/routes/importer.dart';
import 'package:flutter_app/app/routes/src/background_notification_click_listener.dart';
import 'package:flutter_app/app/routes/src/dynamic_link_listener.dart';
import 'package:flutter_app/app/routes/src/foreground_notification_click_listener.dart';
import 'package:flutter_app/app/routes/src/incoming_share_listener.dart';
import 'package:flutter_app/app/routes/src/notification_token_listener.dart';
import 'package:flutter_app/app/routes/src/review_prompt_listener.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:nested/nested.dart';
import 'package:packages_application/common.dart';
import 'package:packages_designsystem/theme.dart';
import 'package:packages_designsystem/widgets.dart';

class App extends HookConsumerWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // アプリの共通情報
    final appBuildConfig = ref.watch(appBuildConfigProvider);

    // テーマ設定
    final themeMode = ref.watch(themeModeProvider);
    final lightTheme = ref.watch(
      appThemeProvider(brightness: Brightness.light),
    );
    final darkTheme = ref.watch(appThemeProvider(brightness: Brightness.dark));

    return MaterialApp.router(
      title: appBuildConfig.appName,
      builder: (_, child) => Nested(
        children: const [
          ResponsiveAutoScaleBox(),
          LoaderOverlay(),
          AppUpdateListener(),
          AppReactiveFormConfig(),
          RouteObserverContainer(),
          DynamicLinkListener(),
          ForegroundNotificationClickListener(),
          BackgroundNotificationClickListener(),
          NotificationTokenListener(),
          IncomingShareListener(),
          ReviewPromptListener(),
        ],
        child: child,
      ),
      scrollBehavior: ScrollConfiguration.of(
        context,
      ).copyWith(physics: const BouncingScrollPhysics()),

      // Router
      routerConfig: ref.watch(goRouterProvider),

      // Slang
      locale: TranslationProvider.of(context).flutterLocale,
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,

      scaffoldMessengerKey: SnackBarManager.rootScaffoldMessengerKey,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
    );
  }
}
