const {
  getChildPurchaseStatus,
  getPurchaseStatus,
} = require('./purchase-status');

/**
 * Composes the buyer suggestion update with a recalculation of the status
 * stored on the item. Previous apps write `notPurchased` for a purchase
 * without a planned date, so the value is corrected here.
 * The latest documents are read instead of the event payload, which keeps the
 * result independent of the order in which events are delivered.
 * @param {Object} dependencies handler dependencies
 * @return {Function} Firestore purchase write handler
 */
function createPurchaseWriteHandler({db, updateSuggestion}) {
  return async (event) => {
    await updateSuggestion(event);

    const {groupId, purchaseId} = event.params;
    // A purchase shares its ID with the item.
    const itemRef = db.doc(`groups/${groupId}/items/${purchaseId}`);
    const purchaseRef = db.doc(`groups/${groupId}/purchases/${purchaseId}`);

    await db.runTransaction(async (transaction) => {
      const item = await transaction.get(itemRef);
      if (!item.exists) {
        return;
      }
      const purchase = await transaction.get(purchaseRef);
      const purchaseStatus = getPurchaseStatus(purchase);
      const childViewPurchaseStatus =
        getChildPurchaseStatus(purchase, purchaseStatus);
      const current = item.data();
      if (current.purchaseStatus === purchaseStatus &&
          current.childViewPurchaseStatus === childViewPurchaseStatus) {
        return;
      }
      transaction.update(itemRef, {
        purchaseStatus,
        childViewPurchaseStatus,
      });
    });
  };
}

module.exports = {createPurchaseWriteHandler};
