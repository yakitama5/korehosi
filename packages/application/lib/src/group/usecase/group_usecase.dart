import 'package:collection/collection.dart';
import 'package:packages_application/i18n/strings.g.dart';
import 'package:packages_application/src/common/config/web_app_config.dart';
import 'package:packages_application/src/common/mixin/run_usecase_mixin.dart';
import 'package:packages_application/src/common/usecase/analytics_usecase.dart';
import 'package:packages_application/src/group/config/group_config.dart';
import 'package:packages_application/src/group/state/current_group_id_provider.dart';
import 'package:packages_application/src/group/state/group_provider.dart';
import 'package:packages_application/src/user/state/auth_user_provider.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'group_usecase.g.dart';

@Riverpod(keepAlive: true)
GroupUsecase groupUsecase(Ref ref) => GroupUsecase(ref);

typedef LocationBuilder = String Function(String shareLinkId);

/// グループに関するユースケース
class GroupUsecase with RunUsecaseMixin {
  const GroupUsecase(this.ref);

  final Ref ref;

  /// グループを取得
  Stream<Group?> fetch({required GroupId groupId}) =>
      ref.read(groupRepositoryProvider).fetch(groupId: groupId);

  /// 現在のグループを取得
  Future<GroupId?> fetchCurrentGroupId() async {
    return ref.read(userSessionRepositoryProvider).fetchCurrentGroupId();
  }

  /// 現在のグループを設定
  Future<void> setCurrentGroupId({required GroupId groupId}) => execute(
    ref,
    action: () =>
        ref.read(currentGroupIdProvider.notifier).set(groupId: groupId),
  );

  /// 現在のグループを削除
  Future<void> removeCurrentGroupId() => execute(
    ref,
    action: () => ref.read(currentGroupIdProvider.notifier).remove(),
  );

  /// グループを追加
  Future<void> add({required String name}) async {
    await execute(
      ref,
      action: () async {
        // 現在のユーザー情報を取得
        final userId = await ref.read(
          authUserProvider.selectAsync((data) => data?.id),
        );
        if (userId == null) {
          return;
        }

        // 登録
        await ref
            .read(groupRepositoryProvider)
            .add(
              name: name,
              joinUids: [userId],
              ownerUid: userId,
              itemCount: groupConfig.initialItemCount,
              premium: groupConfig.initialPremium,
            );
      },
    );
  }

  /// グループを更新
  Future<void> update({required GroupId groupId, required String name}) async {
    // 更新
    await execute(
      ref,
      action: () => ref
          .read(groupRepositoryProvider)
          .update(groupId: groupId, name: name),
    );
  }

  /// グループを削除
  Future<void> delete({required GroupId groupId}) => execute(
    ref,
    action: () async {
      // 削除後はユーザー情報が更新されるため、先に取得しておく
      final user = await ref.read(authUserProvider.future);
      await ref.read(groupRepositoryProvider).delete(groupId: groupId);
      await _switchCurrentGroupFrom(groupId: groupId, user: user);
    },
  );

  /// グループから脱退
  ///
  /// 所有者はグループを脱退できない。所有者向けの操作はグループ削除とする。
  Future<void> leave({required GroupId groupId}) => execute(
    ref,
    action: () async {
      final user = await ref.read(authUserProvider.future);
      if (user == null) {
        throw const BusinessException(BusinessExceptionType.notAuth);
      }

      final group = await ref
          .read(groupRepositoryProvider)
          .fetch(groupId: groupId)
          .first;
      if (group?.ownerUid == user.id) {
        throw const BusinessException(
          BusinessExceptionType.leaveGroupPolicyOwner,
        );
      }

      await ref
          .read(groupRepositoryProvider)
          .leave(groupId: groupId, userId: user.id);
      await _switchCurrentGroupFrom(groupId: groupId, user: user);
    },
  );

  /// 選択中のグループを脱退・削除した場合、残りのグループへ切り替える。
  Future<void> _switchCurrentGroupFrom({
    required GroupId groupId,
    required User? user,
  }) async {
    final sessionRepository = ref.read(userSessionRepositoryProvider);
    if (sessionRepository.fetchCurrentGroupId() != groupId) {
      return;
    }

    final nextGroupId = user?.joinGroupIds
        ?.where((joinedGroupId) => joinedGroupId != groupId)
        .firstOrNull;
    if (nextGroupId == null) {
      await sessionRepository.removeCurrentGroupId();
    } else {
      await sessionRepository.setCurrentGroupId(groupId: nextGroupId);
    }
    ref.invalidate(currentGroupIdProvider);
  }

  /// グループの欲しい物上限を解放する
  Future<void> upgradeLimitedReleasePlan({required GroupId groupId}) async {
    await execute(
      ref,
      action: () async {
        // 対象の取得
        final group = await ref.read(groupProvider(groupId: groupId).future);
        if (group == null) {
          throw const BusinessException(
            BusinessExceptionType.updateTargetNotFound,
          );
        }

        // アプリ内課金を行う
        await ref
            .read(appInPurchaseServiceProvider)
            .purchaseLimitedReleasePlan();

        // アプリ内の購入ステータスを更新
        await ref
            .read(groupRepositoryProvider)
            .update(groupId: groupId, name: group.name);
      },
    );
  }

  /// グループに参加する
  Future<void> joinGroup({required ShareLinkId shareLinkId}) => execute(
    ref,
    action: () async {
      final JoinGroupErrorCode? code;
      var result = InviteJoinOutcome.failed;
      try {
        code = await ref
            .read(groupRepositoryProvider)
            .joinGroup(shareLinkId: shareLinkId);
        result = switch (code) {
          null => InviteJoinOutcome.success,
          JoinGroupErrorCode.joinedGroup => InviteJoinOutcome.alreadyJoined,
          JoinGroupErrorCode.invalidDate => InviteJoinOutcome.expired,
          JoinGroupErrorCode.overCount => InviteJoinOutcome.overLimit,
          JoinGroupErrorCode.invalidRequest => InviteJoinOutcome.invalid,
          JoinGroupErrorCode.notAuth => InviteJoinOutcome.notAuth,
        };
      } finally {
        trackEvent(ref, InviteJoinResult(result: result));
      }

      switch (code) {
        case null:
          // do nothing
          break;
        case JoinGroupErrorCode.joinedGroup:
          throw const BusinessException(
            BusinessExceptionType.joinGroupPolicyJoinedGroup,
          );
        case JoinGroupErrorCode.notAuth:
          throw const BusinessException(
            BusinessExceptionType.joinGroupPolicyNotAuth,
          );
        case JoinGroupErrorCode.invalidDate:
          throw const BusinessException(
            BusinessExceptionType.joinGroupPolicyExpired,
          );
        case JoinGroupErrorCode.overCount:
          throw const BusinessException(
            BusinessExceptionType.joinGroupPolicyLimitOver,
          );
        case JoinGroupErrorCode.invalidRequest:
          throw const BusinessException(
            BusinessExceptionType.joinGroupPolicyInvalidShareLink,
          );
      }
    },
    // 画面自体がローディング表示のため、ローディング表示を別途行わない
    disableLoading: true,
  );

  /// 招待先が参加済みのグループであれば、そのIDを返す
  ///
  /// 分からない場合はnull。
  Future<GroupId?> findJoinedGroupId({required ShareLinkId shareLinkId}) async {
    try {
      final link = await ref
          .read(groupRepositoryProvider)
          .fetchShareLink(shareLinkId: shareLinkId)
          .first;
      final user = await ref.read(authUserProvider.future);
      final joinGroupIds = user?.joinGroupIds ?? const <GroupId>[];
      return link != null && joinGroupIds.contains(link.groupId)
          ? link.groupId
          : null;
    } on Object catch (_) {
      // データの不整合などのErrorでも、結果画面は表示できるようにする
      return null;
    }
  }

  /// グループの共有リンクを生成する
  Future<String> buildShareLink({
    required GroupId groupId,
    // 画面のパスはあくまでプレゼンテーション層に依存するので、builderで指定してもらう
    required LocationBuilder locationBuilder,
  }) => execute(
    ref,
    action: () async {
      // 共有リンク用のデータを登録
      final shareLinkId = await ref
          .read(groupRepositoryProvider)
          .addShareLink(groupId: groupId, validDays: groupConfig.validDays);

      // DynamicLinkの作成
      final path = locationBuilder(shareLinkId);
      final uri = Uri.parse(webAppConfig.appWebUrL + path);
      // プレビューは第三者にも見えるため、グループ名や招待者名は含めない
      return ref
          .read(deepLinkServiceProvider)
          .buildLink(
            uri: uri,
            title: i18n.group.inviteLink.title,
            description: i18n.group.inviteLink.description,
            imageUrl: '${webAppConfig.appWebUrL}/icons/Icon-512.png',
          );
    },
  );

  /// 「欲しい物の登録数上限解除」の商品情報を取得
  Future<AppInPurchaseProduct?> fetchLimitedReleasePlan() {
    return ref.read(appInPurchaseServiceProvider).fetchLimitedReleasePlan();
  }
}
