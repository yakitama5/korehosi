import 'package:flutter_app/app/routes/src/providers/go_router_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:packages_application/group.dart';
import 'package:packages_application/item.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/notification.dart';

typedef SelectNotificationGroup = Future<void> Function(GroupId groupId);
typedef OpenNotificationPath = void Function(String path);
typedef RefreshNotificationTarget = void Function();

/// 通知が発生したグループを選択してから、通知先を開く。
Future<void> openNotification({
  required NotificationMessage message,
  required SelectNotificationGroup selectGroup,
  required RefreshNotificationTarget refresh,
  required OpenNotificationPath openPath,
}) async {
  final path = message.path;
  if (path == null || path.isEmpty) {
    return;
  }

  final groupId = message.groupId;
  if (groupId != null) {
    await selectGroup(groupId);
  }

  // 通知の内容と違う、キャッシュした古い状況を表示しないようにする
  refresh();
  openPath(path);
}

Future<void> navigateFromNotification(
  WidgetRef ref,
  NotificationMessage message,
) => openNotification(
  message: message,
  selectGroup: (groupId) =>
      ref.read(currentGroupIdProvider.notifier).set(groupId: groupId),
  refresh: ref.read(itemUsecaseProvider).refreshItemProviders,
  openPath: ref.read(goRouterProvider).go,
);
