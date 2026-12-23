import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/group.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/user.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  final first = GroupId('first');
  final second = GroupId('second');

  late _FakeUserSessionRepository session;
  late List<GroupId> joinGroupIds;
  late ProviderContainer container;

  setUp(() {
    session = _FakeUserSessionRepository(currentGroupId: first);
    joinGroupIds = [first, second];
    container = ProviderContainer(
      overrides: [
        userSessionRepositoryProvider.overrideWithValue(session),
        authUserProvider.overrideWith(
          (ref) => User(
            id: UserId('uid'),
            ageGroup: AgeGroup.adult,
            joinGroupIds: joinGroupIds,
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(itemsSearchQueryProvider, (_, _) {});
  });

  String? wanterName() => container.read(itemsSearchQueryProvider).wanterName;

  Future<void> settle() async {
    await container.read(currentGroupIdProvider.future);
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> select() async {
    await settle();
    container.read(itemsSearchQueryProvider.notifier)
      ..changeMinimumWishRank(2)
      ..changeWanterName('Hanako');
  }

  test('keeps the wanter when the group is loaded first', () async {
    container
        .read(itemsSearchQueryProvider.notifier)
        .changeWanterName('Hanako');
    await settle();

    expect(wanterName(), 'Hanako');
  });

  test('keeps the wanter when the same group is set again', () async {
    await select();
    await container.read(currentGroupIdProvider.notifier).set(groupId: first);
    await settle();

    expect(wanterName(), 'Hanako');
  });

  test('clears only the wanter when the group is switched', () async {
    await select();
    await container.read(currentGroupIdProvider.notifier).set(groupId: second);
    await settle();

    expect(wanterName(), isNull);
    expect(container.read(itemsSearchQueryProvider).minimumWishRank, 2);
  });

  test('clears the wanter when the group is left or deleted', () async {
    await select();
    joinGroupIds = [second];
    container.invalidate(authUserProvider);
    await settle();

    expect(await container.read(currentGroupIdProvider.future), second);
    expect(wanterName(), isNull);
  });

  test('clears the wanter when no group is selected', () async {
    await select();
    joinGroupIds = [];
    await container.read(currentGroupIdProvider.notifier).remove();
    await settle();

    expect(wanterName(), isNull);
  });
}

class _FakeUserSessionRepository implements UserSessionRepository {
  _FakeUserSessionRepository({this.currentGroupId});

  GroupId? currentGroupId;

  @override
  GroupId? fetchCurrentGroupId() => currentGroupId;

  @override
  Future<void> setCurrentGroupId({required GroupId groupId}) async =>
      currentGroupId = groupId;

  @override
  Future<void> removeCurrentGroupId() async => currentGroupId = null;

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
