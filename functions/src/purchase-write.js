const {syncPurchaseStatus} = require('./purchase-status-sync');

/**
 * Composes a recalculation of the status stored on the item with the buyer
 * suggestion update. Previous apps write `notPurchased` for a purchase without
 * a planned date and the adult status of a surprise, so the values are
 * corrected here. The status comes first so that a failed suggestion update
 * cannot leave a surprise visible.
 * The latest documents are read instead of the event payload, which keeps the
 * result independent of the order in which events are delivered.
 * @param {Object} dependencies handler dependencies
 * @return {Function} Firestore purchase write handler
 */
function createPurchaseWriteHandler({db, updateSuggestion}) {
  return async (event) => {
    const {groupId, purchaseId} = event.params;
    // A purchase shares its ID with the item.
    await syncPurchaseStatus({db, groupId, itemId: purchaseId});

    await updateSuggestion(event);
  };
}

module.exports = {createPurchaseWriteHandler};
