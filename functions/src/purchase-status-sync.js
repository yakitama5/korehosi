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
 * @param {Object} params transaction parameters
 * @return {Promise<boolean>} whether the item was updated
 */
function syncPurchaseStatus({db, groupId, itemId}) {
  const itemRef = db.doc(`groups/${groupId}/items/${itemId}`);
  // A purchase shares its ID with the item.
  const purchaseRef = db.doc(`groups/${groupId}/purchases/${itemId}`);

  return db.runTransaction(async (transaction) => {
    const item = await transaction.get(itemRef);
    if (!item.exists) {
      return false;
    }
    const purchase = await transaction.get(purchaseRef);
    const purchaseStatus = getPurchaseStatus(purchase);
    const childViewPurchaseStatus =
      getChildPurchaseStatus(purchase, purchaseStatus);
    const current = item.data();
    if (current.purchaseStatus === purchaseStatus &&
        current.childViewPurchaseStatus === childViewPurchaseStatus) {
      return false;
    }
    transaction.update(itemRef, {purchaseStatus, childViewPurchaseStatus});
    return true;
  });
}

/**
 * @param {Object} dependencies handler dependencies
 * @return {Function} scheduled handler recalculating every item
 */
function createDailyStatusHandler({db, logger}) {
  return async () => {
    const items = (await db.collectionGroup('items').get()).docs;
    let updated = 0;
    let failed = 0;

    for (let i = 0; i < items.length; i += CONCURRENCY) {
      await Promise.all(items.slice(i, i + CONCURRENCY).map(async (item) => {
        const groupId = item.ref.parent.parent.id;
        try {
          if (await syncPurchaseStatus({db, groupId, itemId: item.ref.id})) {
            updated++;
          }
        } catch (err) {
          // 一部の失敗で残りの更新を止めない
          failed++;
          logger.error(`Failed to update ${item.ref.path}:`, err);
        }
      }));
    }

    logger.log(
      `Purchase status: ${items.length} items, ${updated} updated, ` +
      `${failed} failed`,
    );
  };
}

module.exports = {createDailyStatusHandler, syncPurchaseStatus};
