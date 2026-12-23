import 'package:flutter/material.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:gap/gap.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';

/// 招待からの参加に失敗した場合の結果
enum JoinGroupResult {
  invalid,
  expired,
  joined,
  limitOver,
  notAuth,

  /// 通信エラーなど、参加できたか分からない場合
  unknown;

  factory JoinGroupResult.from(Object error) => switch (error) {
    BusinessException(:final exceptionType) => switch (exceptionType) {
      BusinessExceptionType.joinGroupPolicyInvalidShareLink => invalid,
      BusinessExceptionType.joinGroupPolicyExpired => expired,
      BusinessExceptionType.joinGroupPolicyJoinedGroup => joined,
      BusinessExceptionType.joinGroupPolicyLimitOver => limitOver,
      BusinessExceptionType.joinGroupPolicyNotAuth => notAuth,
      _ => unknown,
    },
    _ => unknown,
  };

  bool get canRetry => switch (this) {
    limitOver || notAuth || unknown => true,
    invalid || expired || joined => false,
  };
}

/// 参加の結果と、次に行える操作を表示する
class JoinGroupResultView extends StatelessWidget {
  const JoinGroupResultView({
    super.key,
    required this.result,
    required this.onShowGroups,
    required this.onRetry,
    this.onOpenGroup,
  });

  final JoinGroupResult result;
  final VoidCallback onShowGroups;
  final VoidCallback onRetry;

  /// 参加済みのグループが分かる場合のみ指定する
  final VoidCallback? onOpenGroup;

  @override
  Widget build(BuildContext context) {
    final messages = i18n.group.shareLinkPage.result;
    final (title, message) = switch (result) {
      JoinGroupResult.invalid => (
        messages.invalid.title,
        messages.invalid.message,
      ),
      JoinGroupResult.expired => (
        messages.expired.title,
        messages.expired.message,
      ),
      JoinGroupResult.joined => (
        messages.joined.title,
        messages.joined.message,
      ),
      JoinGroupResult.limitOver => (
        messages.limitOver.title,
        messages.limitOver.message,
      ),
      JoinGroupResult.notAuth => (
        messages.notAuth.title,
        messages.notAuth.message,
      ),
      JoinGroupResult.unknown => (
        messages.unknown.title,
        messages.unknown.message,
      ),
    };
    final theme = Theme.of(context);

    final actions = [
      if (onOpenGroup != null) (messages.openGroup, onOpenGroup!),
      // 通信エラーなどは、まず再試行を勧める
      if (result == JoinGroupResult.unknown ||
          result == JoinGroupResult.notAuth)
        (messages.retry, onRetry),
      (messages.showGroups, onShowGroups),
      if (result == JoinGroupResult.limitOver) (messages.retry, onRetry),
    ];

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          child: PagePadding(
            child: ConstrainedTabletBox(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const Gap(16),
                  Text(message, textAlign: TextAlign.center),
                  const Gap(32),
                  for (final (index, (label, onPressed)) in actions.indexed)
                    ExpandWidthContainer(
                      child: index == 0
                          ? FilledButton(
                              onPressed: onPressed,
                              child: Text(label),
                            )
                          : OutlinedButton(
                              onPressed: onPressed,
                              child: Text(label),
                            ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
