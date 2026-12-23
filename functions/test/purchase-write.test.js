const assert = require('node:assert/strict');
const {createPurchaseWriteHandler} = require('../src/purchase-write');

const itemPath = 'groups/g1/items/i1';
const purchasePath = 'groups/g1/purchases/i1';

const run = async (documents) => {
  const updates = [];
  const suggestions = [];
  const db = {
    doc: (path) => path,
    runTransaction: (action) => action({
      get: async (path) => ({
        exists: documents[path] != null,
        data: () => documents[path],
      }),
      update: (path, data) => updates.push([path, data]),
    }),
  };
  const handler = createPurchaseWriteHandler({
    db,
    updateSuggestion: async (event) => suggestions.push(event),
  });
  const event = {params: {groupId: 'g1', purchaseId: 'i1'}};
  await handler(event);
  assert.deepEqual(suggestions, [event]);
  return updates;
};

describe('purchase write', () => {
  it('corrects the status written by previous apps', async () => {
    const updates = await run({
      [itemPath]: {
        purchaseStatus: 'notPurchased',
        childViewPurchaseStatus: 'notPurchased',
      },
      [purchasePath]: {surprise: false},
    });
    assert.deepEqual(updates, [[itemPath, {
      purchaseStatus: 'purchasePlan',
      childViewPurchaseStatus: 'purchasePlan',
    }]]);
  });

  it('keeps a surprise hidden from children', async () => {
    const updates = await run({
      [itemPath]: {
        purchaseStatus: 'notPurchased',
        childViewPurchaseStatus: 'notPurchased',
      },
      [purchasePath]: {surprise: true},
    });
    assert.deepEqual(updates, [[itemPath, {
      purchaseStatus: 'purchasePlan',
      childViewPurchaseStatus: 'notPurchased',
    }]]);
  });

  it('resets the status when the purchase is gone', async () => {
    const updates = await run({
      [itemPath]: {
        purchaseStatus: 'purchasePlan',
        childViewPurchaseStatus: 'purchasePlan',
      },
    });
    assert.deepEqual(updates, [[itemPath, {
      purchaseStatus: 'notPurchased',
      childViewPurchaseStatus: 'notPurchased',
    }]]);
  });

  it('does not write when the status is already correct', async () => {
    const updates = await run({
      [itemPath]: {
        purchaseStatus: 'purchasePlan',
        childViewPurchaseStatus: 'notPurchased',
      },
      [purchasePath]: {surprise: true},
    });
    assert.deepEqual(updates, []);
  });

  it('does nothing when the item is gone', async () => {
    assert.deepEqual(await run({[purchasePath]: {surprise: false}}), []);
  });
});
