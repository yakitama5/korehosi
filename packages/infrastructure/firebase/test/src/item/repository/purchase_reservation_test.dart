import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure_firebase/src/item/repository/purchase_reservation.dart';
import 'package:packages_domain/common.dart';

void main() {
  Matcher throwsBusiness(BusinessExceptionType type) => throwsA(
    isA<BusinessException>().having((e) => e.exceptionType, 'type', type),
  );

  const notFound = BusinessExceptionType.updateTargetNotFound;
  const reserved = BusinessExceptionType.purchaseAlreadyReserved;

  group('ensureReservable', () {
    test('accepts an item without a purchase', () {
      ensureReservable(itemExists: true, purchaseExists: false);
    });

    test('rejects a deleted item', () {
      expect(
        () => ensureReservable(itemExists: false, purchaseExists: false),
        throwsBusiness(notFound),
      );
    });

    test('rejects a reserved item', () {
      expect(
        () => ensureReservable(itemExists: true, purchaseExists: true),
        throwsBusiness(reserved),
      );
    });
  });

  group('ensureEditable', () {
    test('accepts the reserver', () {
      ensureEditable(itemExists: true, reservedUid: 'me', userId: 'me');
    });

    test('rejects a missing item or purchase', () {
      expect(
        () =>
            ensureEditable(itemExists: false, reservedUid: 'me', userId: 'me'),
        throwsBusiness(notFound),
      );
      expect(
        () => ensureEditable(itemExists: true, reservedUid: null, userId: 'me'),
        throwsBusiness(notFound),
      );
    });

    test('rejects a purchase reserved by another user', () {
      expect(
        () => ensureEditable(itemExists: true, reservedUid: 'a', userId: 'me'),
        throwsBusiness(reserved),
      );
    });
  });

  group('runReservation', () {
    Future<void> fail(String code, {required Future<bool> Function() check}) =>
        runReservation(
          transaction: () async => throw FirebaseException(
            plugin: 'cloud_firestore',
            code: code,
          ),
          isReserved: check,
        );

    Matcher throwsFirebase(String code) => throwsA(
      isA<FirebaseException>().having((e) => e.code, 'code', code),
    );

    for (final code in [
      'permission-denied',
      'aborted',
      'failed-precondition',
    ]) {
      test('reports $code on a reserved item as a conflict', () async {
        await expectLater(
          fail(code, check: () async => true),
          throwsBusiness(reserved),
        );
      });
    }

    test('keeps the error when the item is not reserved', () async {
      await expectLater(
        fail('permission-denied', check: () async => false),
        throwsFirebase('permission-denied'),
      );
    });

    test('keeps unrelated errors without reading again', () async {
      await expectLater(
        fail('unavailable', check: () async => throw StateError('read')),
        throwsFirebase('unavailable'),
      );
    });

    test('keeps the error when the purchase cannot be read', () async {
      await expectLater(
        fail(
          'permission-denied',
          check: () async => throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'unavailable',
          ),
        ),
        throwsFirebase('permission-denied'),
      );
    });
  });
}
