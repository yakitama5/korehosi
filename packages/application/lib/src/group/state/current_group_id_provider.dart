import 'package:packages_application/src/group/usecase/group_usecase.dart';
import 'package:packages_application/src/user/state/auth_user_provider.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'current_group_id_provider.g.dart';

/// 現在のグループID
// @Riverpod(keepAlive: true)
// Future<String?> currentGroupId(CurrentGroupIdRef ref) =>
//     ref.read(groupUsecaseProvider).fetchCurrentGroupId();

/// 現在のグループID
@Riverpod(keepAlive: true)
class CurrentGroupId extends _$CurrentGroupId {
  /// 端末に保存した選択中のグループが参加グループに含まれない場合
  /// (所有者による削除など)は、残りのグループを返却する。
  /// 保存値は書き換えないため、ユーザー情報の反映が遅れても自動で戻る。
  @override
  FutureOr<GroupId?> build() async {
    final joinGroupIdsFuture = ref.watch(
      authUserProvider.selectAsync((user) => user?.joinGroupIds),
    );
    final savedGroupId = await ref
        .read(groupUsecaseProvider)
        .fetchCurrentGroupId();
    final joinGroupIds = await joinGroupIdsFuture;
    if (savedGroupId == null ||
        joinGroupIds == null ||
        joinGroupIds.contains(savedGroupId)) {
      return savedGroupId;
    }
    return joinGroupIds.firstOrNull;
  }

  Future<void> set({required GroupId groupId}) async {
    await ref
        .read(userSessionRepositoryProvider)
        .setCurrentGroupId(groupId: groupId);
    ref.invalidateSelf();
  }

  Future<void> remove() async {
    await ref.read(userSessionRepositoryProvider).removeCurrentGroupId();
    ref.invalidateSelf();
    // state = const AsyncValue.data(null);
  }
}
