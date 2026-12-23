import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:flutter/foundation.dart';
import 'package:infrastructure_firebase/src/common/enum/firestore_columns.dart';
import 'package:infrastructure_firebase/src/common/extension/firebase_auth_user_extension.dart';
import 'package:infrastructure_firebase/src/common/state/firebase_auth_provider.dart';
import 'package:infrastructure_firebase/src/common/state/firebase_functions_provider.dart';
import 'package:infrastructure_firebase/src/common/state/firestore_provider.dart';
import 'package:infrastructure_firebase/src/common/state/google_sign_in_provider.dart';
import 'package:infrastructure_firebase/src/group/model/firestore_group_model.dart';
import 'package:infrastructure_firebase/src/group/state/firestore_group_provider.dart';
import 'package:infrastructure_firebase/src/user/model/firestore_user_model.dart';
import 'package:infrastructure_firebase/src/user/state/firestore_participant_provider.dart';
import 'package:infrastructure_firebase/src/user/state/firestore_user_provider.dart';
import 'package:packages_core/util.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/riverpod.dart';

/// Firebaseを利用したリポジトリの実装
class FirebaseUserRepository implements UserRepository {
  const FirebaseUserRepository(this.ref);

  final Ref ref;

  /// 認証ユーザー
  auth.User? get _currentUser => ref.read(firebaseAuthProvider).currentUser;

  @override
  Stream<User?> fetch({required UserId userId}) {
    return ref
        .read(userDocumentRefProvider(userId: userId))
        .snapshots()
        .where((s) {
          // 読み込み中のドキュメントが存在する場合はスキップ
          final doc = s.data();
          return doc == null || !doc.fieldValuePending;
        })
        .map((snap) => snap.data()?.toDomainModel());
  }

  @override
  Stream<List<User>> fetchByGroupId({required GroupId groupId}) => ref
      // グループの参加者はセキュリティの観点からユーザーコレクションではなく、専用のコレクションからアクセスする
      .read(participantCollectionRefProvider(groupId: groupId))
      .snapshots()
      // 読み込み中のドキュメントが存在する場合はスキップ
      .where(
        (s) =>
            s.docs.where((element) => element.data().fieldValuePending).isEmpty,
      )
      .map((snap) => snap.docs.map((e) => e.data().toDomainModel()).toList());

  @override
  Future<void> signUp({
    required AgeGroup ageGroup,
    String? name,
    required String groupName,
    required bool premium,
  }) async {
    // 認証 (すでに認証だけしていたらIDの取得だけ)
    final authUid = await _authSignUp();

    // 新しいドキュメントを取得
    final userDocRef = ref.read(userDocumentRefProvider(userId: authUid));
    final groupDocRef = ref.read(groupDocumentRefProvider());

    // Firestore用のモデルに変換
    final userId = userDocRef.id;
    final groupId = groupDocRef.id;
    final user = FirestoreUserModel(
      id: userId,
      ageGroup: ageGroup,
      name: name,
      joinGroupIds: [groupId],
    );
    final group = FirestoreGroupModel(
      id: groupDocRef.id,
      name: groupName,
      joinUids: [userId],
      ownerUid: userId,
      premium: premium,
    );

    // 同時に登録
    await ref.read(firestoreProvider).runTransaction((transaction) async {
      return transaction.set(userDocRef, user).set(groupDocRef, group);
    });
  }

  @override
  Future<void> update({
    required UserId userId,
    String? name,
  }) async {
    final docRef = ref.read(userDocumentRefProvider(userId: userId));
    try {
      await docRef.update(
        userProfileUpdateData(
          name: name,
          updatedAt: FieldValue.serverTimestamp(),
        ),
      );
    } on FirebaseException catch (error) {
      final exceptionType = userProfileUpdateBusinessExceptionType(error.code);
      if (exceptionType != null) {
        throw BusinessException(exceptionType);
      }
      rethrow;
    }
  }

  @override
  Future<void> delete({required UserId userId}) async {
    final functions = ref.read(firebaseFunctionsProvider);
    final result = await functions
        .httpsCallable('v2DeleteUser')
        .call<Map<String, dynamic>>();
    await handleDeleteUserResponse(
      data: result.data,
      signOut: ref.read(firebaseAuthProvider).signOut,
    );
  }

  @override
  Stream<AuthStatus?> fetchAuthStatus() {
    return ref.read(firebaseAuthProvider).userChanges().map((authUser) {
      if (authUser == null) {
        return null;
      }
      return authUser.authStatus;
    });
  }

  @override
  Future<AuthStatus> signInAnonymously() async {
    // 匿名ログイン
    final credential = await ref.read(firebaseAuthProvider).signInAnonymously();

    // 結果を変換
    return credential.user!.authStatus;
  }

  @override
  Future<AuthStatus> signInWithApple() async {
    // プラットフォームに応じた認証
    final credential = await (kIsWeb
        ? _signInWithAppleByWeb()
        : _signInWithAppleByMobile());

    // 変換して返却
    return credential.user!.authStatus;
  }

  @override
  Future<AuthStatus> signInWithGoogle() async {
    // TODO(yakitama5): Web専用のやり方をサポートする
    final credential = await _signInWithGoogleByMobile();
    return credential.user!.authStatus;
  }

  @override
  Future<void> signOut() {
    return ref.read(firebaseAuthProvider).signOut();
  }

  @override
  Future<void> unlinkWithApple() {
    return _unlinkWithProviderId(auth.AppleAuthProvider.PROVIDER_ID);
  }

  @override
  Future<void> unlinkWithGoogle() {
    return _unlinkWithProviderId(auth.GoogleAuthProvider.PROVIDER_ID);
  }

  /// 認証状態に関するSignUp処理
  Future<UserId> _authSignUp() async {
    // 認証済の場合は現在の認証情報を返して終わり
    final currentUser = _currentUser;
    if (currentUser != null) {
      return UserId(currentUser.uid);
    }

    // 未認証の場合は匿名ログインを行う
    final user = await signInAnonymously();
    return user.userId;
  }

  /// モバイル用のAppleサインイン
  Future<auth.UserCredential> _signInWithAppleByMobile() {
    final firebaseAuth = ref.read(firebaseAuthProvider);
    final appleProvider = auth.AppleAuthProvider();
    final current = _currentUser;

    // 新規か既存アカウント連携の判定を行う
    if (current != null) {
      return current.linkWithProvider(appleProvider);
    } else {
      return firebaseAuth.signInWithProvider(appleProvider);
    }
  }

  /// Web用のAppleサインイン
  Future<auth.UserCredential> _signInWithAppleByWeb() {
    final firebaseAuth = ref.read(firebaseAuthProvider);
    final appleProvider = auth.AppleAuthProvider();
    final current = _currentUser;

    // 新規か既存アカウント連携の判定を行う
    if (current != null) {
      return current.linkWithPopup(appleProvider);
    } else {
      return firebaseAuth.signInWithPopup(appleProvider);
    }
  }

  /// Mobile用のGoogleサインイン
  Future<auth.UserCredential> _signInWithGoogleByMobile() async {
    try {
      final googleSignIn = ref.read(googleSignInProvider);
      final account = await googleSignIn.authenticate();

      final credential = auth.GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );

      // 現在のユーザー情報があれば連携する
      final current = _currentUser;
      if (current != null) {
        return await current.linkWithCredential(credential);
      } else {
        return await ref
            .read(firebaseAuthProvider)
            .signInWithCredential(credential);
      }
    } on Exception catch (error) {
      logger.e(error.toString());
      throw const BusinessException(BusinessExceptionType.googleSignInUnknown);
    }
  }

  /// 連携アカウントの解除
  Future<auth.User?> _unlinkWithProviderId(String providerId) async {
    // 認証されてなければNG
    final user = _currentUser;

    // 認証済か否か
    final linkedProvider =
        user?.providerData
            .where((u) => u.providerId == providerId)
            .isNotEmpty ??
        false;
    // 他の連携アカウントが存在するか否か
    final linkedMultiProvider = user != null && user.providerData.length >= 2;
    if (!linkedProvider || !linkedMultiProvider) {
      throw const BusinessException(
        BusinessExceptionType.signInPolicyLinkedAccount,
      );
    }

    return _currentUser?.unlink(providerId);
  }
}

@visibleForTesting
Map<String, Object?> userProfileUpdateData({
  required String? name,
  required Object updatedAt,
}) => {
  'name': name,
  FirestoreColumns.updatedAt.fieldName: updatedAt,
};

@visibleForTesting
BusinessExceptionType? userProfileUpdateBusinessExceptionType(
  String errorCode,
) => switch (errorCode) {
  'not-found' => BusinessExceptionType.updateTargetNotFound,
  _ => null,
};

BusinessExceptionType? deleteUserBusinessExceptionType(String? errorCode) =>
    switch (errorCode) {
      'not-auth' => BusinessExceptionType.notAuth,
      'owns-group' => BusinessExceptionType.deleteUserPolicyGroupOwner,
      _ => null,
    };

Future<void> handleDeleteUserResponse({
  required Map<String, dynamic> data,
  required Future<void> Function() signOut,
}) async {
  final errorCodeValue = data['errorCode'];
  if (errorCodeValue != null && errorCodeValue is! String) {
    throw const UnknownException();
  }
  final errorCode = errorCodeValue as String?;
  final exceptionType = deleteUserBusinessExceptionType(errorCode);
  if (exceptionType != null) {
    throw BusinessException(exceptionType);
  }
  if (errorCode != null) {
    throw const UnknownException();
  }
  await signOut();
}
