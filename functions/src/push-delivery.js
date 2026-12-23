const INVALID_TOKEN_CODES = new Set([
  'messaging/invalid-registration-token',
  'messaging/registration-token-not-registered',
]);
const CLAIM_TTL_MILLISECONDS = 10 * 60 * 1000;

/**
 * @param {Error} reason messaging error
 * @return {boolean} whether the token should be removed
 */
function isInvalidTokenError(reason) {
  return reason && INVALID_TOKEN_CODES.has(reason.code);
}

/**
 * @param {*} value possible Date or Firestore Timestamp
 * @return {*} converted date, or the value itself
 */
function toDate(value) {
  return value && typeof value.toDate === 'function' ? value.toDate() : value;
}

/**
 * Sends one push notification at most once. The delivery record is claimed
 * before sending, so a retried event skips devices that already received it.
 * @param {Object} params delivery parameters
 * @return {Promise<void>} rejects only when the send should be retried
 */
async function deliverOnce({
  db,
  messaging,
  clock,
  logger,
  deliveryId,
  metadata,
  token,
  tokenRefs,
  message,
}) {
  const deliveryRef = db.collection('messageNotificationDeliveries')
    .doc(deliveryId);
  const claimedAt = clock();
  const claimed = await db.runTransaction(async (transaction) => {
    const delivery = await transaction.get(deliveryRef);
    if (delivery.exists) {
      const data = delivery.data();
      const activeUntil = toDate(data.claimExpiresAt);
      if (data.status === 'sent' ||
          (data.status === 'pending' && activeUntil instanceof Date &&
            activeUntil > claimedAt)) {
        return false;
      }
    }
    transaction.set(deliveryRef, {
      ...metadata,
      status: 'pending',
      claimedAt,
      claimExpiresAt: new Date(claimedAt.getTime() + CLAIM_TTL_MILLISECONDS),
    });
    return true;
  });
  if (!claimed) return;

  try {
    await messaging.send(message);
  } catch (sendError) {
    if (isInvalidTokenError(sendError)) {
      await Promise.all([
        ...tokenRefs.map((ref) => ref.delete()),
        deliveryRef.set(
          {status: 'invalid-token', failedAt: clock()},
          {merge: true},
        ),
      ]);
      return;
    }
    // Release the claim so that a retry sends to this device again.
    await deliveryRef.delete();
    throw sendError;
  }

  // The notification was sent. Failing to record it must not send it again,
  // so the claim is left pending and the error is not propagated.
  try {
    await deliveryRef.set({status: 'sent', sentAt: clock()}, {merge: true});
  } catch (recordError) {
    logger.error('Failed to record a delivery', {
      deliveryId,
      code: recordError.code,
    });
  }
}

module.exports = {CLAIM_TTL_MILLISECONDS, deliverOnce, isInvalidTokenError};
