const {PURCHASE_STATUS} = require('./purchase-status');

/**
 * @param {*} value possible array of user IDs
 * @return {string[]|null} user IDs, or null when the value is not an array
 */
function memberUids(value) {
  return Array.isArray(value) ?
    value.filter((uid) => typeof uid === 'string' && uid.length > 0) : null;
}

/**
 * Releases one unfinished reservation of a user who is no longer a member.
 * Purchased records are kept for the history and the analysis.
 * Everything is read again inside the transaction so that a user who joined
 * again or a purchase changed in the meantime is left untouched.
 * @param {Object} params transaction parameters
 * @return {Promise<boolean>} whether the reservation was released
 */
function releaseReservation({db, groupId, purchaseId, uid}) {
  const groupPath = `groups/${groupId}`;
  const purchaseRef = db.doc(`${groupPath}/purchases/${purchaseId}`);
  // A purchase shares its ID with the item.
  const itemRef = db.doc(`${groupPath}/items/${purchaseId}`);

  return db.runTransaction(async (transaction) => {
    const group = await transaction.get(db.doc(groupPath));
    const joinUids = group.exists ? memberUids(group.data().joinUids) : null;
    if (joinUids === null || joinUids.includes(uid)) {
      return false;
    }
    const purchase = await transaction.get(purchaseRef);
    if (!purchase.exists || purchase.data().uid !== uid ||
        purchase.data().sentAt != null) {
      return false;
    }
    const item = await transaction.get(itemRef);

    transaction.delete(purchaseRef);
    if (item.exists) {
      transaction.update(itemRef, {
        purchaseStatus: PURCHASE_STATUS.NOT_PURCHASED,
        childViewPurchaseStatus: PURCHASE_STATUS.NOT_PURCHASED,
      });
    }
    return true;
  });
}

/**
 * @param {Object} dependencies handler dependencies
 * @return {Function} Firestore group update handler
 */
function createMemberRemovedHandler({db}) {
  return async (event) => {
    const before = memberUids(event.data.before.data().joinUids);
    const after = memberUids(event.data.after.data().joinUids);
    if (before === null || after === null) {
      return;
    }

    const {groupId} = event.params;
    for (const uid of before.filter((value) => !after.includes(value))) {
      const purchases = await db.collection(`groups/${groupId}/purchases`)
        .where('uid', '==', uid).get();
      for (const purchase of purchases.docs) {
        if (purchase.data().sentAt == null) {
          await releaseReservation(
            {db, groupId, purchaseId: purchase.id, uid},
          );
        }
      }
    }
  };
}

module.exports = {
  createMemberRemovedHandler,
  memberUids,
  releaseReservation,
};
