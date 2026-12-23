const assert = require('node:assert/strict');
const {describe, it} = require('mocha');
const {createItemWriteHandler} = require('../src/item-write');

const itemPath = 'groups/group-1/items/item-1';
const purchasePath = 'groups/group-1/purchases/item-1';
const params = {groupId: 'group-1', itemId: 'item-1'};

const statuses = (purchaseStatus, child = purchaseStatus) => ({
  purchaseStatus,
  childViewPurchaseStatus: child,
});
const notPurchased = statuses('notPurchased');
const planned = statuses('purchasePlan');

const snapshot = (data) => ({exists: data != null, data: () => data});
const written = (before, after) =>
  ({data: {before: snapshot(before), after: snapshot(after)}, params});

/**
 * Runs the handler against the latest documents.
 * @param {Object} event item write event
 * @param {Object} documents current documents by path
 * @return {Promise<Object>} operations in the order they were made
 */
const run = async (event, documents, {failingSuggestion = false} = {}) => {
  const calls = [];
  const db = {
    doc: (path) => ({
      path,
      delete: async () => calls.push(['delete', path]),
    }),
    runTransaction: (action) => {
      calls.push(['transaction']);
      return action({
        get: async (ref) => snapshot(documents[ref.path]),
        update: (ref, data) => calls.push(['update', ref.path, data]),
      });
    },
  };
  const handler = createItemWriteHandler({
    db,
    updateSuggestion: async (received) => {
      assert.equal(received, event);
      if (failingSuggestion) throw new Error('unavailable');
      calls.push(['suggestion']);
    },
  });
  if (failingSuggestion) {
    await assert.rejects(handler(event), /unavailable/);
  } else {
    await handler(event);
  }
  return calls;
};

describe('item write handler', () => {
  it('deletes the protected purchase after an item is deleted', async () => {
    const calls = await run(written(planned, undefined), {});

    assert.deepEqual(calls, [['suggestion'], ['delete', purchasePath]]);
  });

  it('does not read or delete anything after an ordinary edit', async () => {
    const calls = await run(
      written({name: 'a', ...planned}, {name: 'b', ...planned}), {});

    assert.deepEqual(calls, [['suggestion']]);
  });

  it('corrects an outdated status restored by a previous app', async () => {
    // 予約の前に読んだ値で、商品全体を書き戻す
    const calls = await run(written(planned, notPurchased), {
      [itemPath]: notPurchased,
      [purchasePath]: {surprise: false},
    });

    assert.deepEqual(calls, [
      ['transaction'], ['update', itemPath, planned], ['suggestion'],
    ]);
  });

  const revealing = statuses('purchasePlan', 'notPurchased');
  for (const [name, before] of [
    ['created', undefined],
    ['edited', revealing],
  ]) {
    it(`removes the adult status from a ${name} item`, async () => {
      const calls = await run(written(before, revealing), {
        [itemPath]: revealing,
        [purchasePath]: {surprise: true},
      });

      assert.deepEqual(calls, [
        ['transaction'], ['update', itemPath, notPurchased], ['suggestion'],
      ]);
    });
  }

  it('does not write again for its own update', async () => {
    const calls = await run(written(revealing, notPurchased), {
      [itemPath]: notPurchased,
      [purchasePath]: {surprise: true},
    });

    assert.deepEqual(calls, [['transaction'], ['suggestion']]);
  });

  it('corrects the status even if the suggestion fails', async () => {
    const calls = await run(
      written(notPurchased, revealing),
      {[itemPath]: revealing, [purchasePath]: {surprise: true}},
      {failingSuggestion: true},
    );

    assert.deepEqual(calls, [
      ['transaction'], ['update', itemPath, notPurchased],
    ]);
  });
});
