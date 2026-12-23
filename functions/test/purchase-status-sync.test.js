const assert = require('node:assert/strict');
const {createDailyStatusHandler} = require('../src/purchase-status-sync');

const itemDoc = (id) => ({
  ref: {
    id,
    path: `groups/g1/items/${id}`,
    parent: {parent: {id: 'g1'}},
  },
});

const notPurchased = {
  purchaseStatus: 'notPurchased',
  childViewPurchaseStatus: 'notPurchased',
};

const run = async ({listed, documents, failing}) => {
  const updates = [];
  const errors = [];
  const db = {
    collectionGroup: () => ({get: async () => ({docs: listed.map(itemDoc)})}),
    doc: (path) => path,
    // 読み取りはトランザクション内だけで行う
    runTransaction: (action) => action({
      get: async (path) => {
        if (path === failing) throw new Error('unavailable');
        return {
          exists: documents[path] != null,
          data: () => documents[path],
        };
      },
      update: (path, data) => updates.push([path, data]),
    }),
  };
  await createDailyStatusHandler({
    db,
    logger: {log: () => {}, error: (...args) => errors.push(args)},
  })();
  return {updates, errors};
};

describe('daily purchase status', () => {
  it('updates only outdated items from the latest documents', async () => {
    const {updates} = await run({
      listed: ['planned', 'unchanged', 'deleted'],
      documents: {
        'groups/g1/items/planned': notPurchased,
        'groups/g1/purchases/planned': {surprise: false},
        'groups/g1/items/unchanged': notPurchased,
        // 一覧の取得後に削除された項目
        'groups/g1/purchases/deleted': {surprise: false},
      },
    });

    assert.deepEqual(updates, [['groups/g1/items/planned', {
      purchaseStatus: 'purchasePlan',
      childViewPurchaseStatus: 'purchasePlan',
    }]]);
  });

  it('continues after a failed item', async () => {
    const {updates, errors} = await run({
      listed: ['broken', 'planned'],
      failing: 'groups/g1/items/broken',
      documents: {
        'groups/g1/items/planned': notPurchased,
        'groups/g1/purchases/planned': {surprise: true, sentAt: new Date()},
      },
    });

    assert.deepEqual(updates.map(([path]) => path), [
      'groups/g1/items/planned',
    ]);
    assert.equal(errors.length, 1);
  });
});
