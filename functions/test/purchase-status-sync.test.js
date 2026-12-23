const assert = require('node:assert/strict');
const {
  createDailyStatusHandler,
  syncPurchaseStatus,
} = require('../src/purchase-status-sync');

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

  const stored = (status) => ({
    purchaseStatus: status,
    childViewPurchaseStatus: status,
  });
  const cases = [
    ['a surprise plan', {surprise: true}, 'notPurchased'],
    ['a plan', {surprise: false}, 'purchasePlan'],
    ['a sent surprise', {surprise: true, sentAt: new Date()}, 'purchased'],
    ['a sent item', {surprise: false, sentAt: new Date()}, 'purchased'],
    ['no purchase', undefined, 'notPurchased'],
  ];

  for (const [name, purchase, status] of cases) {
    it(`stores only the status for children: ${name}`, async () => {
      const {updates} = await run({
        listed: ['gift'],
        documents: {
          // 旧アプリや以前の版が残した値
          'groups/g1/items/gift': {
            purchaseStatus: 'old',
            childViewPurchaseStatus: status,
          },
          'groups/g1/purchases/gift': purchase,
        },
      });

      assert.deepEqual(updates, [['groups/g1/items/gift', stored(status)]]);
    });
  }

  it('does not write with dryRun', async () => {
    const db = {
      doc: (path) => path,
      runTransaction: (action) => action({
        get: async (path) => ({
          exists: true,
          data: () => path.includes('/items/') ?
            stored('notPurchased') : {surprise: false},
        }),
        update: assert.fail,
      }),
    };

    assert.equal(await syncPurchaseStatus(
      {db, groupId: 'g1', itemId: 'gift', dryRun: true}), true);
  });
});
