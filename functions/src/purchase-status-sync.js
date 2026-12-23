const {
  getChildPurchaseStatus,
  getPurchaseStatus,
} = require('./purchase-status');

// 一括更新で同時に実行するトランザクション数
const CONCURRENCY = 20;

/**
 * Recalculates the status stored on an item from its purchase. Both documents
 * are read in the same transaction as the write, so a change made in the
 * meantime is never overwritten with an outdated value.
 *
 * Both fields hold the status children may see: previous apps require
 * `purchaseStatus`, but children can read items. Adults derive their status
 * from the purchase.
 * @param {Object} params transaction parameters
 * @return {Promise<boolean>} whether the item was updated, or would be updated
 * with `dryRun`
 */
function syncPurchaseStatus({db, groupId, itemId, dryRun = false}) {
  const itemRef = db.doc(`groups/${groupId}/items/${itemId}`);
  // A purchase shares its ID with the item.
  const purchaseRef = db.doc(`groups/${groupId}/purchases/${itemId}`);

  return db.runTransaction(async (transaction) => {
    const item = await transaction.get(itemRef);
    if (!item.exists) {
      return false;
    }
    const purchase = await transaction.get(purchaseRef);
    const status =
      getChildPurchaseStatus(purchase, getPurchaseStatus(purchase));
    const current = item.data();
    // Not writing an unchanged value also keeps the item trigger from calling
    // itself again.
    if (current.purchaseStatus === status &&
        current.childViewPurchaseStatus === status) {
      return false;
    }
    if (!dryRun) {
      transaction.update(itemRef, {
        purchaseStatus: status,
        childViewPurchaseStatus: status,
      });
    }
    return true;
  });
}

/**
 * Recalculates every item.
 * @param {Object} params parameters
 * @return {Promise<Object>} numbers of checked, updated and failed items
 */
async function syncAllPurchaseStatuses({db, logger, dryRun = false}) {
  const items = (await db.collectionGroup('items').get()).docs;
  let updated = 0;
  let failed = 0;

  for (let i = 0; i < items.length; i += CONCURRENCY) {
    await Promise.all(items.slice(i, i + CONCURRENCY).map(async (item) => {
      const groupId = item.ref.parent.parent.id;
      try {
        const params = {db, groupId, itemId: item.ref.id, dryRun};
        if (await syncPurchaseStatus(params)) {
          updated++;
        }
      } catch (err) {
        // 一部の失敗で残りの更新を止めない
        failed++;
        logger.error(`Failed to update ${item.ref.path}:`, err);
      }
    }));
  }

  return {items: items.length, updated, failed};
}

/**
 * @param {Object} dependencies handler dependencies
 * @return {Function} scheduled handler recalculating every item
 */
function createDailyStatusHandler({db, logger}) {
  return async () => {
    const {items, updated, failed} =
      await syncAllPurchaseStatuses({db, logger});

    logger.log(
      `Purchase status: ${items} items, ${updated} updated, ` +
      `${failed} failed`,
    );
  };
}

module.exports = {
  createDailyStatusHandler,
  syncAllPurchaseStatuses,
  syncPurchaseStatus,
};
