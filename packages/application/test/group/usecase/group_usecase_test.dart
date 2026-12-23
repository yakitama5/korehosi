import 'package:flutter_test/flutter_test.dart';
import 'package:packages_application/group.dart' hide group;
import 'package:packages_application/user.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  final leavingGroupId = GroupId('leaving');
  final nextGroupId = GroupId('next');
  final userId = UserId('member');

  test('leave passes the authenticated user to the repository', () async {
    final repository = _FakeGroupRepository(
      groups: {
        leavingGroupId: _group(leavingGroupId, ownerId: UserId('owner')),
      },
    );
    final session = _FakeUserSessionRepository(currentGroupId: nextGroupId);
    final container = _container(
      repository: repository,
      session: session,
      user: _user(userId, [leavingGroupId, nextGroupId]),
    );
    addTearDown(container.dispose);

    await container.read(groupUsecaseProvider).leave(groupId: leavingGroupId);

    expect(repository.leftGroupId, leavingGroupId);
    expect(repository.leftUserId, userId);
    expect(session.currentGroupId, nextGroupId);
  });

  test('leave switches the current group to another joined group', () async {
    final repository = _FakeGroupRepository(
      groups: {
        leavingGroupId: _group(leavingGroupId, ownerId: UserId('owner')),
      },
    );
    final session = _FakeUserSessionRepository(currentGroupId: leavingGroupId);
    final container = _container(
      repository: repository,
      session: session,
      user: _user(userId, [leavingGroupId, nextGroupId]),
    );
    addTearDown(container.dispose);

    await container.read(groupUsecaseProvider).leave(groupId: leavingGroupId);

    expect(session.currentGroupId, nextGroupId);
  });

  test('leave clears the current group when no joined group remains', () async {
    final repository = _FakeGroupRepository(
      groups: {
        leavingGroupId: _group(leavingGroupId, ownerId: UserId('owner')),
      },
    );
    final session = _FakeUserSessionRepository(currentGroupId: leavingGroupId);
    final container = _container(
      repository: repository,
      session: session,
      user: _user(userId, [leavingGroupId]),
    );
    addTearDown(container.dispose);

    await container.read(groupUsecaseProvider).leave(groupId: leavingGroupId);

    expect(session.currentGroupId, isNull);
  });

  final deleteCases = <(String, GroupId, List<GroupId>, GroupId?)>[
    (
      'keeps the current group when another one is deleted',
      nextGroupId,
      [leavingGroupId, nextGroupId],
      nextGroupId,
    ),
    (
      'switches to a remaining group',
      leavingGroupId,
      [leavingGroupId, nextGroupId],
      nextGroupId,
    ),
    (
      'clears the current group when none remains',
      leavingGroupId,
      [leavingGroupId],
      null,
    ),
  ];
  for (final (name, current, joined, expected) in deleteCases) {
    test('delete $name', () async {
      final repository = _FakeGroupRepository(groups: {});
      final session = _FakeUserSessionRepository(currentGroupId: current);
      final container = _container(
        repository: repository,
        session: session,
        user: _user(userId, joined),
      );
      addTearDown(container.dispose);

      await container
          .read(groupUsecaseProvider)
          .delete(groupId: leavingGroupId);

      expect(repository.deletedGroupId, leavingGroupId);
      expect(session.currentGroupId, expected);
    });
  }

  final currentCases = <(String, GroupId?, List<GroupId>?, GroupId?)>[
    ('has no saved group', null, [nextGroupId], null),
    ('has no joined groups yet', leavingGroupId, null, leavingGroupId),
    (
      'keeps a joined group',
      nextGroupId,
      [leavingGroupId, nextGroupId],
      nextGroupId,
    ),
    (
      'falls back from a removed group',
      leavingGroupId,
      [
        nextGroupId,
      ],
      nextGroupId,
    ),
    ('has nothing to fall back to', leavingGroupId, [], null),
  ];
  for (final (name, saved, joined, expected) in currentCases) {
    test('current group ID $name', () async {
      final session = _FakeUserSessionRepository(currentGroupId: saved);
      final container = _container(
        repository: _FakeGroupRepository(groups: {}),
        session: session,
        user: _user(userId, joined),
      );
      addTearDown(container.dispose);

      expect(await container.read(currentGroupIdProvider.future), expected);
      expect(session.currentGroupId, saved);
    });
  }

  test('an owner cannot leave their group', () async {
    final repository = _FakeGroupRepository(
      groups: {
        leavingGroupId: _group(leavingGroupId, ownerId: userId),
      },
    );
    final session = _FakeUserSessionRepository(currentGroupId: leavingGroupId);
    final container = _container(
      repository: repository,
      session: session,
      user: _user(userId, [leavingGroupId]),
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(groupUsecaseProvider).leave(groupId: leavingGroupId),
      throwsA(
        isA<BusinessException>().having(
          (error) => error.exceptionType,
          'exceptionType',
          BusinessExceptionType.leaveGroupPolicyOwner,
        ),
      ),
    );

    expect(repository.leftGroupId, isNull);
    expect(session.currentGroupId, leavingGroupId);
  });

  test('buildShareLink sends a preview without identifying details', () async {
    final service = _FakeDeepLinkService();
    final container = ProviderContainer(
      overrides: [
        groupRepositoryProvider.overrideWithValue(
          _FakeGroupRepository(groups: {}, addedShareLinkId: 'secret-id'),
        ),
        deepLinkServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);

    final link = await container
        .read(groupUsecaseProvider)
        .buildShareLink(
          groupId: leavingGroupId,
          locationBuilder: (id) => '/share_link/$id',
        );

    expect(link, 'short-url');
    expect(service.uri, Uri.parse('/share_link/secret-id'));
    expect(service.title, 'これほしい！への招待');
    expect(service.description, 'リンクを開くと、ほしいものリストのグループに参加できます');
    expect(service.imageUrl, '/icons/Icon-512.png');
    for (final text in [
      service.title!,
      service.description!,
      service.imageUrl!,
    ]) {
      expect(text, isNot(contains('secret-id')));
      expect(text, isNot(contains(leavingGroupId.value)));
    }
  });

  group('findJoinedGroupId', () {
    final shareLinkId = ShareLinkId('invite');

    Future<GroupId?> find(Stream<ShareLink?> link) {
      final container = _container(
        repository: _FakeGroupRepository(groups: {}, shareLink: link),
        session: _FakeUserSessionRepository(),
        user: _user(userId, [nextGroupId]),
      );
      addTearDown(container.dispose);
      return container
          .read(groupUsecaseProvider)
          .findJoinedGroupId(shareLinkId: shareLinkId);
    }

    ShareLink link(GroupId groupId) => ShareLink(
      id: shareLinkId,
      groupId: groupId,
      validDays: 3,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    test('returns the group of the link when already joined', () async {
      expect(await find(Stream.value(link(nextGroupId))), nextGroupId);
    });

    test('returns null when the group is not joined', () async {
      expect(await find(Stream.value(link(leavingGroupId))), isNull);
    });

    test('returns null when the link is missing or fails to load', () async {
      expect(await find(Stream.value(null)), isNull);
      expect(await find(Stream.error(Exception('offline'))), isNull);
      expect(await find(Stream.error(StateError('bad data'))), isNull);
    });
  });
}

ProviderContainer _container({
  required _FakeGroupRepository repository,
  required _FakeUserSessionRepository session,
  required User user,
}) => ProviderContainer(
  overrides: [
    groupRepositoryProvider.overrideWithValue(repository),
    userSessionRepositoryProvider.overrideWithValue(session),
    authUserProvider.overrideWith((ref) => user),
  ],
);

User _user(UserId id, List<GroupId>? joinGroupIds) => User(
  id: id,
  ageGroup: AgeGroup.adult,
  joinGroupIds: joinGroupIds,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Group _group(GroupId id, {required UserId ownerId}) => Group(
  id: id,
  name: id.value,
  joinUids: const [],
  ownerUid: ownerId,
  itemCount: 0,
  premium: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _FakeGroupRepository implements GroupRepository {
  _FakeGroupRepository({
    required this.groups,
    this.shareLink,
    this.addedShareLinkId,
  });

  final Map<GroupId, Group> groups;
  final Stream<ShareLink?>? shareLink;
  final String? addedShareLinkId;
  GroupId? leftGroupId;
  UserId? leftUserId;
  GroupId? deletedGroupId;

  @override
  Stream<Group?> fetch({required GroupId groupId}) =>
      Stream.value(groups[groupId]);

  @override
  Future<void> leave({required GroupId groupId, required UserId userId}) async {
    leftGroupId = groupId;
    leftUserId = userId;
  }

  @override
  Future<void> add({
    required String name,
    required List<UserId> joinUids,
    required UserId ownerUid,
    int? itemCount,
    required bool premium,
  }) => throw UnimplementedError();

  @override
  Future<String> addShareLink({
    required GroupId groupId,
    required int validDays,
  }) async => addedShareLinkId!;

  @override
  Future<void> delete({required GroupId groupId}) async {
    deletedGroupId = groupId;
  }

  @override
  Stream<ShareLink?> fetchShareLink({required ShareLinkId shareLinkId}) =>
      shareLink ?? (throw UnimplementedError());

  @override
  Future<JoinGroupErrorCode?> joinGroup({required ShareLinkId shareLinkId}) =>
      throw UnimplementedError();

  @override
  Future<void> update({required GroupId groupId, required String name}) =>
      throw UnimplementedError();
}

class _FakeUserSessionRepository implements UserSessionRepository {
  _FakeUserSessionRepository({this.currentGroupId});

  GroupId? currentGroupId;

  @override
  GroupId? fetchCurrentGroupId() => currentGroupId;

  @override
  Future<void> removeCurrentGroupId() async {
    currentGroupId = null;
  }

  @override
  Future<void> setCurrentGroupId({required GroupId groupId}) async {
    currentGroupId = groupId;
  }

  @override
  ViewLayout? fetchItemsPageViewLayout() => throw UnimplementedError();

  @override
  String? fetchRegisteredToken({required UserId userId}) =>
      throw UnimplementedError();

  @override
  DateTime? fetchTokenTimestamp({
    required UserId userId,
    required String token,
  }) => throw UnimplementedError();

  @override
  bool fetchTokenReleasePending() => throw UnimplementedError();

  @override
  Future<void> removeTokenTimestamp({required UserId userId}) =>
      throw UnimplementedError();

  @override
  Future<void> updateTokenReleasePending({required bool pending}) =>
      throw UnimplementedError();

  @override
  Future<void> updateItemsPageViewLayout({required ViewLayout viewLayout}) =>
      throw UnimplementedError();

  @override
  Future<void> updateTokenTimestamp({
    required UserId userId,
    required String token,
    required DateTime dateTime,
  }) => throw UnimplementedError();
}

class _FakeDeepLinkService implements DeepLinkService {
  Uri? uri;
  String? title;
  String? description;
  String? imageUrl;

  @override
  Future<String> buildLink({
    required Uri uri,
    required String title,
    required String description,
    String? imageUrl,
  }) async {
    this.uri = uri;
    this.title = title;
    this.description = description;
    this.imageUrl = imageUrl;
    return 'short-url';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
