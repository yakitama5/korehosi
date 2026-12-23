const {syncPurchaseStatus} = require('./purchase-status-sync');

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
    await syncPurchaseStatus({db, groupId, itemId: purchaseId});
  };
}

module.exports = {createPurchaseWriteHandler};
