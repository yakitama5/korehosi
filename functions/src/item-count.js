// アプリの itemConfig.limitItemCount と対。補正の件数表示にだけ使う。
const FREE_ITEM_LIMIT = 30;

/**
 * Stores the actual number of items on the group. The items are counted again
 * instead of adding or subtracting, so repeated and reordered events end up
 * with the same value. A missing group is never created again.
 * @param {Object} params transaction parameters
 * @return {Promise<boolean>} whether the stored count was changed
 */
function syncItemCount({db, groupId}) {
  const groupRef = db.collection('groups').doc(groupId);
  return db.runTransaction(async (transaction) => {
    const group = await transaction.get(groupRef);
    if (!group.exists) {
      return false;
    }
    const items = await transaction.get(groupRef.collection('items').count());
    const itemCount = items.data().count;
    if (group.data().itemCount === itemCount) {
      return false;
    }
    transaction.update(groupRef, {itemCount});
    return true;
  });
}

/**
 * @param {Object} dependencies handler dependencies
 * @return {Function} Firestore item write handler
 */
function createItemCountHandler({db}) {
  return async (event) => {
    // Editing an item does not change the number of items.
    if (event.data.before.exists === event.data.after.exists) {
      return;
    }
    await syncItemCount({db, groupId: event.params.groupId});
  };
}

/**
 * Corrects the stored count of every group. With reset, the counts are
 * returned to 0, which lifts the limit again.
 * @param {Firestore} db Firestore instance
 * @param {Object} options correction options
 * @return {Promise<Object>} group counts
 */
async function recountGroupItems(
  db,
  {dryRun = true, reset = false, logger = console} = {},
) {
  const summary = {groups: 0, updated: 0, freeGroupsAtLimit: 0};
  for await (const group of db.collection('groups').stream()) {
    const {itemCount, premium} = group.data();
    const items = await group.ref.collection('items').count().get();
    const actual = items.data().count;
    summary.groups++;
    if (premium !== true && actual >= FREE_ITEM_LIMIT) {
      summary.freeGroupsAtLimit++;
    }

    if (reset) {
      // A missing count is already treated as unlimited by the app.
      if (itemCount == null || itemCount === 0) continue;
      if (!dryRun) {
        try {
          await group.ref.update({itemCount: 0});
        } catch (error) {
          // Skips only a group deleted during the reset (NOT_FOUND).
          if (error.code !== 5) throw error;
          continue;
        }
      }
      summary.updated++;
    } else if (dryRun) {
      if (itemCount !== actual) summary.updated++;
    } else if (await syncItemCount({db, groupId: group.id})) {
      summary.updated++;
    }
  }
  logger.log(`${dryRun ? 'DRY RUN' : 'APPLY'}${reset ? ' (reset)' : ''}: ` +
    JSON.stringify(summary));
  return summary;
}

module.exports = {createItemCountHandler, recountGroupItems, syncItemCount};
