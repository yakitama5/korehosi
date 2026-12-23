// SDKの型を差し替えて、送る値を確認する
// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/group/model/firestore_group_model.dart';
import 'package:infrastructure_firebase/src/group/repository/firebase_group_repository.dart';
import 'package:infrastructure_firebase/src/group/state/firestore_group_provider.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  Future<void> rename(_Document document) {
    final container = ProviderContainer(
      overrides: [
        groupRepositoryProvider.overrideWith(FirebaseGroupRepository.new),
        groupDocumentRefProvider.overrideWith((ref, arg) => document),
      ],
    );
    addTearDown(container.dispose);
    return container
        .read(groupRepositoryProvider)
        .update(groupId: GroupId('group'), name: 'New name');
  }

  test('renames a group by sending only the name and update time', () async {
    final document = _Document(exists: true);

    await rename(document);

    final sent = document.updates.single;
    expect(sent.keys, unorderedEquals(<String>['name', 'updatedAt']));
    expect(sent['name'], 'New name');
    expect(sent['updatedAt'], isA<FieldValue>());
  });

  test('does not rename a missing group', () async {
    final document = _Document(exists: false);

    await expectLater(
      rename(document),
      throwsA(
        isA<BusinessException>().having(
          (error) => error.exceptionType,
          'exceptionType',
          BusinessExceptionType.updateTargetNotFound,
        ),
      ),
    );
    expect(document.updates, isEmpty);
  });

  test('leave transaction payload uses Firestore string values', () {
    expect(firestoreLeaveUserValues(UserId('user')), ['user']);
    expect(firestoreLeaveGroupValues(GroupId('group')), ['group']);
  });

  test('converts delete group responses into exceptions', () {
    expect(() => handleDeleteGroupResponse({}), returnsNormally);
    expect(
      () => handleDeleteGroupResponse({'errorCode': 'not-auth'}),
      throwsA(
        isA<BusinessException>().having(
          (error) => error.exceptionType,
          'exceptionType',
          BusinessExceptionType.notAuth,
        ),
      ),
    );
    expect(
      () => handleDeleteGroupResponse({'errorCode': 'not-owner'}),
      throwsA(isA<UnknownException>()),
    );
  });
}

class _Document implements DocumentReference<FirestoreGroupModel> {
  _Document({required this.exists});

  final bool exists;
  final updates = <Map<Object, Object?>>[];

  @override
  Future<DocumentSnapshot<FirestoreGroupModel>> get([
    GetOptions? options,
  ]) async => _Snapshot(exists);

  @override
  Future<void> update(Map<Object, Object?> data) async => updates.add(data);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Snapshot implements DocumentSnapshot<FirestoreGroupModel> {
  _Snapshot(this.exists);

  @override
  final bool exists;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
