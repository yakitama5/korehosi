const {syncPurchaseStatus} = require('./purchase-status-sync');

/**
 * Previous apps save the whole document when an item is edited, so they can
 * restore a status read before the latest reservation or release.
 * @param {DocumentSnapshot} before item before the write
 * @param {DocumentSnapshot} after item after the write
 * @return {boolean} whether the stored status may be outdated
 */
function needsStatusSync(before, after) {
  if (!before.exists) {
    return true;
  }
  const previous = before.data();
  const current = after.data();
  return previous.purchaseStatus !== current.purchaseStatus ||
    previous.childViewPurchaseStatus !== current.childViewPurchaseStatus ||
    current.purchaseStatus !== current.childViewPurchaseStatus;
}

/**
 * Composes the item suggestion update with the recalculation of the stored
 * status and server-side purchase cleanup.
 * Children may delete items, but purchase details remain adult-only, so the
 * related purchase must be removed with Admin SDK privileges.
 * @param {Object} dependencies handler dependencies
 * @return {Function} Firestore item write handler
 */
function createItemWriteHandler({db, updateSuggestion}) {
  return async (event) => {
    const {before, after} = event.data;
    const {groupId, itemId} = event.params;

    if (after.exists) {
      // Before the suggestion, so that its failure cannot leave a secret.
      if (needsStatusSync(before, after)) {
        await syncPurchaseStatus({db, groupId, itemId});
      }
      await updateSuggestion(event);
      return;
    }

    await updateSuggestion(event);
    await db.doc(`groups/${groupId}/purchases/${itemId}`).delete();
  };
}

module.exports = {createItemWriteHandler};
