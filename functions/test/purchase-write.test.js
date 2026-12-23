const assert = require('node:assert/strict');
const {createPurchaseWriteHandler} = require('../src/purchase-write');

const itemPath = 'groups/g1/items/i1';
const purchasePath = 'groups/g1/purchases/i1';

const run = async (documents, {failingSuggestion = false} = {}) => {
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
    updateSuggestion: async (event) => {
      if (failingSuggestion) throw new Error('unavailable');
      suggestions.push(event);
    },
  });
  const event = {params: {groupId: 'g1', purchaseId: 'i1'}};
  if (failingSuggestion) {
    await assert.rejects(handler(event), /unavailable/);
  } else {
    await handler(event);
    assert.deepEqual(suggestions, [event]);
  }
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

  const surpriseByPreviousApp = {
    [itemPath]: {
      purchaseStatus: 'purchasePlan',
      childViewPurchaseStatus: 'notPurchased',
    },
    [purchasePath]: {surprise: true},
  };
  const hidden = [[itemPath, {
    purchaseStatus: 'notPurchased',
    childViewPurchaseStatus: 'notPurchased',
  }]];

  it('removes the adult status of a surprise', async () => {
    assert.deepEqual(await run(surpriseByPreviousApp), hidden);
  });

  it('hides a surprise even if the suggestion fails', async () => {
    const updates =
      await run(surpriseByPreviousApp, {failingSuggestion: true});
    assert.deepEqual(updates, hidden);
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
        purchaseStatus: 'notPurchased',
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
