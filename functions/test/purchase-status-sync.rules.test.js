const assert = require('node:assert/strict');
const {
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {deleteApp, initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {createDailyStatusHandler} = require('../src/purchase-status-sync');

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';

let adminApp;
let db;
let testEnv;

describe('daily purchase status with Firestore', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({projectId});
    adminApp = initializeApp({projectId}, 'purchase-status-rules-test');
    db = getFirestore(adminApp);
  });

  after(async () => {
    await deleteApp(adminApp);
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
  });

  it('keeps a reservation made while the job is running', async () => {
    await db.doc('groups/family/items/item').set({
      purchaseStatus: 'notPurchased',
      childViewPurchaseStatus: 'notPurchased',
    });
    // 項目の一覧を取得した直後に、予約が登録される状況
    const racing = {
      collectionGroup: (name) => ({
        get: async () => {
          const items = await db.collectionGroup(name).get();
          await db.doc('groups/family/purchases/item').set({surprise: false});
          await db.doc('groups/family/items/item').update({
            purchaseStatus: 'purchasePlan',
            childViewPurchaseStatus: 'purchasePlan',
          });
          return items;
        },
      }),
      doc: (path) => db.doc(path),
      runTransaction: (action) => db.runTransaction(action),
    };

    await createDailyStatusHandler({
      db: racing,
      logger: {log: () => {}, error: assert.fail},
    })();

    const item = await db.doc('groups/family/items/item').get();
    assert.equal(item.data().purchaseStatus, 'purchasePlan');
    assert.equal(item.data().childViewPurchaseStatus, 'purchasePlan');
  });
});
