const {createHash} = require('node:crypto');
const {deliverOnce} = require('./push-delivery');
const {PURCHASE_STATUS, getPurchaseStatus} = require('./purchase-status');

const MAX_EVENT_AGE_MILLISECONDS = 60 * 60 * 1000;

const TITLES = Object.freeze({
  [PURCHASE_STATUS.PURCHASE_PLAN]: '購入予定になりました',
  [PURCHASE_STATUS.PURCHASED]: '購入済になりました',
  [PURCHASE_STATUS.NOT_PURCHASED]: '購入予定が解除されました',
});

/**
 * @param {DocumentSnapshot} before purchase before the write
 * @param {DocumentSnapshot} after purchase after the write
 * @return {string|null} the new status seen by adults, or null when the status
 * did not change
 */
function purchaseTransition(before, after) {
  const status = getPurchaseStatus(after);
  return getPurchaseStatus(before) === status ? null : status;
}

/**
 * The wording of a surprise reveals nothing, because a child may see the lock
 * screen of an adult's device.
 * @param {Object} params content parameters
 * @return {Object} title and body of the notification
 */
function purchaseNotificationContent({status, surprise, itemName}) {
  if (surprise) {
    return {
      title: 'ほしいものの状況が更新されました',
      body: 'アプリで確認してください',
    };
  }
  return {title: TITLES[status], body: itemName};
}

/**
 * @param {string} eventId event ID, unchanged when the event is redelivered
 * @param {string} token FCM token
 * @return {string} privacy-safe delivery document ID
 */
function purchaseDeliveryId(eventId, token) {
  return createHash('sha256')
    .update(`purchase\0${eventId}\0${token}`)
    .digest('hex');
}

/**
 * @param {Object} params payload parameters
 * @return {Object} Firebase Messaging payload
 */
function purchaseNotificationPayload({content, groupId, itemId, id, token}) {
  return {
    notification: content,
    data: {groupId, path: `/items/item/${itemId}`},
    // Without `click_action` the app is opened by the launcher intent. The
    // same tag keeps a duplicated delivery to one notification on the device.
    android: {notification: {sound: 'default', tag: id}},
    apns: {
      headers: {'apns-collapse-id': id},
      payload: {aps: {badge: 0, sound: 'default'}},
    },
    token,
  };
}

/**
 * Collects the devices of the adult members other than the actor. A device can
 * be registered for several users, so tokens shared with the actor or with a
 * member who is not confirmed to be an adult are left out.
 * @param {Object} params lookup parameters
 * @return {Promise<Map<string, Object[]>>} token to its registrations
 */
async function adultRecipients({db, groupRef, joinUids, actorUid}) {
  const uids = [...new Set([...joinUids, actorUid])]
    .filter((uid) => typeof uid === 'string' && uid.length > 0);
  const users = await Promise.all(uids.map(async (uid) => {
    const [participant, tokens] = await Promise.all([
      groupRef.collection('participants').doc(uid).get(),
      db.collection('users').doc(uid).collection('fcmTokens').get(),
    ]);
    const isRecipient = uid !== actorUid && participant.exists &&
      participant.data().ageGroup === 'adult';
    return {isRecipient, tokens: tokens.docs};
  }));

  const excluded = new Set();
  const recipients = new Map();
  for (const {isRecipient, tokens} of users) {
    for (const tokenDoc of tokens) {
      const {token} = tokenDoc.data();
      if (typeof token !== 'string' || token.length === 0) continue;
      if (!isRecipient) {
        excluded.add(token);
        continue;
      }
      recipients.set(token, [...(recipients.get(token) || []), tokenDoc.ref]);
    }
  }
  for (const token of excluded) {
    recipients.delete(token);
  }
  return recipients;
}

/**
 * Notifies the other adults when the purchase status of an item changes.
 * The `messages` collection is not used because children can read it.
 * @param {Object} dependencies handler dependencies
 * @return {Function} Firestore purchase write handler
 */
function createPurchaseNotificationHandler({
  db,
  messaging,
  logger,
  clock = () => new Date(),
}) {
  return async (event) => {
    // Old events are dropped, which also ends the retries.
    if (clock() - new Date(event.time) > MAX_EVENT_AGE_MILLISECONDS) return;

    const {before, after} = event.data;
    const status = purchaseTransition(before, after);
    if (status === null) return;

    // A purchase shares its ID with the item.
    const {groupId, purchaseId} = event.params;
    const groupRef = db.collection('groups').doc(groupId);
    const [group, item, current] = await Promise.all([
      groupRef.get(),
      groupRef.collection('items').doc(purchaseId).get(),
      groupRef.collection('purchases').doc(purchaseId).get(),
    ]);
    // Deleting an item or a group also removes the purchase.
    if (!group.exists || !item.exists) return;
    // Already undone, or an outdated event delivered out of order.
    if (getPurchaseStatus(current) !== status) return;

    const actorUid = (after.exists ? after : before).data().uid;
    // Reserved again by someone else: their own event notifies it.
    if (current.exists && current.data().uid !== actorUid) return;
    const joinUids = Array.isArray(group.data().joinUids) ?
      group.data().joinUids : [];
    const recipients = await adultRecipients(
      {db, groupRef, joinUids, actorUid},
    );

    // The latest document counts too: the surprise may have been turned on
    // after this event.
    const surprise = [before, after, current]
      .some((doc) => doc.exists && doc.data().surprise !== false);
    const content = purchaseNotificationContent(
      {status, surprise, itemName: item.data().name},
    );

    const results = await Promise.allSettled(
      [...recipients].map(([token, tokenRefs]) => {
        const id = purchaseDeliveryId(event.id, token);
        return deliverOnce({
          db,
          messaging,
          clock,
          logger,
          deliveryId: id,
          metadata: {groupId, purchaseId},
          token,
          tokenRefs,
          message: purchaseNotificationPayload(
            {content, groupId, itemId: purchaseId, id, token},
          ),
        });
      }),
    );

    const codes = results
      .filter((result) => result.status === 'rejected')
      .map((result) => result.reason && result.reason.code);
    if (codes.length > 0) {
      logger.error('Failed to send purchase notifications', {
        groupId,
        purchaseId,
        count: codes.length,
        codes,
      });
      throw new Error('Purchase notification delivery failed');
    }
  };
}

module.exports = {
  createPurchaseNotificationHandler,
  purchaseNotificationContent,
  purchaseTransition,
};
