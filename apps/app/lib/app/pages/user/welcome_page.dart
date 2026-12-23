import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/group/components/pending_invite_banner.dart';
import 'package:flutter_app/app/routes/src/routes_data.dart';
import 'package:flutter_app/gen/assets.gen.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:packages_application/common.dart';
import 'package:packages_designsystem/theme.dart';
import 'package:packages_designsystem/widgets.dart';

class WelcomePage extends HookWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: PagePadding(
          child: SingleChildScrollView(
            child: Column(
              children: [
                PendingInviteBanner(),
                _WelcomeImage(),
                Gap(16),
                _StartButton(),
                Gap(28),
                _AccountLinkButton(),
                Gap(16),
                _Links(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeImage extends HookWidget {
  const _WelcomeImage();

  @override
  Widget build(BuildContext context) {
    final colorScheme = useColorScheme();

    return ConstrainedMobileBox(
      child: ImageAspectRatio(
        child: SvgAssetImage(
          path: Assets.images.onboardDone,
          replaceColors: svgReplaceColorsPrimary
              .map(
                (c) =>
                    SvgReplaceColors(rawColor: c, color: colorScheme.primary),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _StartButton extends HookWidget {
  const _StartButton();

  @override
  Widget build(BuildContext context) {
    final colorScheme = useColorScheme();
    final textTheme = useTextTheme();

    return Column(
      children: [
        ConstrainedTabletBox(
          child: ExpandWidthContainer(
            child: FilledButton(
              onPressed: () => onStart(context),
              child: Text(i18n.user.welcomePage.start),
            ),
          ),
        ),
        Text(
          i18n.user.welcomePage.forFirstTimers,
          style: textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  void onStart(BuildContext context) {
    const OnboardFormRouteData().go(context);
  }
}

class _AccountLinkButton extends HookWidget {
  const _AccountLinkButton();
  @override
  Widget build(BuildContext context) {
    return ConstrainedTabletBox(
      child: ExpandWidthContainer(
        child: OutlinedButton(
          onPressed: () => onAccountLink(context),
          child: Text(i18n.user.welcomePage.accountLink),
        ),
      ),
    );
  }

  void onAccountLink(BuildContext context) {
    const AccountLinkRouteData().go(context);
  }
}

class _Links extends HookWidget {
  const _Links();

  @override
  Widget build(BuildContext context) {
    final helpMessages = i18n.settings.settingsPage.help;
    return Column(
      children: [
        UrlLink(url: urlConfig.howToUse, label: helpMessages.howToUse),
        const Gap(32),
        ExpandWidthContainer(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Flexible(
                child: UrlLink(
                  url: urlConfig.contactUs,
                  label: helpMessages.contactUs,
                ),
              ),
              Flexible(
                child: UrlLink(
                  url: urlConfig.privacyPolicyJa,
                  label: helpMessages.privacyPolicy,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
