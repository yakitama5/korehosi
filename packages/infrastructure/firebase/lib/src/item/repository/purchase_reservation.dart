import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:packages_domain/common.dart';

/// 競合した登録がトランザクションの失敗として返る可能性のあるエラーコード
const _conflictCodes = {'permission-denied', 'aborted', 'failed-precondition'};

/// 新規登録の前提を検証する
void ensureReservable({
  required bool itemExists,
  required bool purchaseExists,
}) {
  if (!itemExists) {
    throw const BusinessException(BusinessExceptionType.updateTargetNotFound);
  }
  if (purchaseExists) {
    throw const BusinessException(
      BusinessExceptionType.purchaseAlreadyReserved,
    );
  }
}

/// 更新の前提を検証する
/// 購入情報がない場合は`reservedUid`に`null`を指定する
void ensureEditable({
  required bool itemExists,
  required String? reservedUid,
  required String userId,
}) {
  if (!itemExists || reservedUid == null) {
    throw const BusinessException(BusinessExceptionType.updateTargetNotFound);
  }
  if (reservedUid != userId) {
    throw const BusinessException(
      BusinessExceptionType.purchaseAlreadyReserved,
    );
  }
}

/// 新規登録を実行する
///
/// 同時登録に負けた側はRulesの評価などでエラーになり得るため、
/// 購入情報が存在する場合は「予約済」として扱う
Future<void> runReservation({
  required Future<void> Function() transaction,
  required Future<bool> Function() isReserved,
}) async {
  try {
    await transaction();
  } on FirebaseException catch (e, stackTrace) {
    var reserved = false;
    if (_conflictCodes.contains(e.code)) {
      try {
        reserved = await isReserved();
      } on FirebaseException {
        // 確認できない場合は元のエラーを通知する
      }
    }
    if (!reserved) {
      Error.throwWithStackTrace(e, stackTrace);
    }
    throw const BusinessException(
      BusinessExceptionType.purchaseAlreadyReserved,
    );
  }
}
