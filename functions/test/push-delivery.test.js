const assert = require('node:assert/strict');
const {
  CLAIM_TTL_MILLISECONDS,
  deliverOnce,
} = require('../src/push-delivery');

const now = new Date('2026-07-23T00:00:00Z');

const run = async (record) => {
  let sends = 0;
  const db = {
    collection: () => ({doc: () => ({set: async () => {}})}),
    runTransaction: async (callback) => callback({
      get: async () => ({exists: true, data: () => record}),
      set: () => {},
    }),
  };
  await deliverOnce({
    db,
    messaging: {send: async () => sends++},
    clock: () => now,
    logger: {error: () => {}},
    deliveryId: 'id',
    metadata: {},
    token: 'token',
    tokenRefs: [],
    message: {},
  });
  return sends;
};

const pending = (offset) => ({
  status: 'pending',
  claimExpiresAt: {toDate: () => new Date(now.getTime() + offset)},
});

describe('push delivery claim', () => {
  it('waits for an active claim', async () => {
    assert.equal(await run(pending(1)), 0);
    assert.equal(await run(pending(CLAIM_TTL_MILLISECONDS)), 0);
  });

  it('takes over an expired claim', async () => {
    assert.equal(await run(pending(0)), 1);
    assert.equal(await run(pending(-1)), 1);
  });
});
