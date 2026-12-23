const assert = require('node:assert/strict');
const {
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {deleteApp, initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {migrateFirestoreData} = require('../src/firestore-migration');
const {createItemWriteHandler} = require('../src/item-write');
const {createDailyStatusHandler} = require('../src/purchase-status-sync');
const {createPurchaseWriteHandler} = require('../src/purchase-write');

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

  const item = () => db.doc('groups/family/items/item');
  const purchase = () => db.doc('groups/family/purchases/item');
  const params = {groupId: 'family', itemId: 'item', purchaseId: 'item'};
  const notPurchased = {
    purchaseStatus: 'notPurchased',
    childViewPurchaseStatus: 'notPurchased',
  };
  const purchaseWritten = () => createPurchaseWriteHandler(
    {db, updateSuggestion: async () => {}})({params});

  it('keeps the latest status for late and repeated events', async () => {
    await item().set(notPurchased);
    for (const surprise of [false, true]) {
      // 予約と解除が済んだ後に、解除・予約の順でイベントが2回ずつ届く
      await purchase().set({surprise});
      await purchase().delete();
      for (let i = 0; i < 4; i++) await purchaseWritten();
      assert.deepEqual((await item().get()).data(), notPurchased);
    }

    // 解除の後に予約し直した状況で、古いイベントが届く
    await purchase().set({surprise: false});
    await purchaseWritten();
    await purchaseWritten();
    assert.equal(
      (await item().get()).data().childViewPurchaseStatus, 'purchasePlan');
  });

  it('migrates every item once', async () => {
    const stored = {
      plan: ['purchasePlan', 'purchasePlan', {surprise: false}],
      surprise: ['purchasePlan', 'notPurchased', {surprise: true}],
      sent: ['purchased', 'purchased', {surprise: true, sentAt: new Date()}],
      outdated: ['purchasePlan', 'purchasePlan', undefined],
    };
    for (const [id, [adult, child, data]] of Object.entries(stored)) {
      await db.doc(`groups/family/items/${id}`)
        .set({purchaseStatus: adult, childViewPurchaseStatus: child});
      if (data) await db.doc(`groups/family/purchases/${id}`).set(data);
    }
    const migrate = async (dryRun) => (await migrateFirestoreData(
      db, {dryRun, logger: {log: () => {}, error: assert.fail}},
    )).syncedStatuses;
    const read = async () => Object.fromEntries(
      (await db.collection('groups/family/items').get()).docs.map((doc) => [
        doc.id,
        [doc.data().purchaseStatus, doc.data().childViewPurchaseStatus],
      ]));
    const before = await read();

    // surprise と outdated だけがずれている
    assert.equal(await migrate(true), 2);
    assert.deepEqual(await read(), before);
    assert.equal(await migrate(false), 2);
    assert.deepEqual(await read(), {
      plan: ['purchasePlan', 'purchasePlan'],
      surprise: ['notPurchased', 'notPurchased'],
      sent: ['purchased', 'purchased'],
      outdated: ['notPurchased', 'notPurchased'],
    });
    assert.equal(await migrate(true), 0);
  });

  it('does not touch the item for a surprise reservation', async () => {
    await item().set(notPurchased);
    const before = await item().get();

    await purchase().set({surprise: true});
    await purchaseWritten();

    // 書き込みがなければ、子どもの購読にも通知されない
    const after = await item().get();
    assert.ok(after.updateTime.isEqual(before.updateTime));
  });

  it('stops after correcting a whole document save', async () => {
    const handler =
      createItemWriteHandler({db, updateSuggestion: async () => {}});
    await item().set(notPurchased);
    await purchase().set({surprise: true});
    let before = await item().get();
    // 旧アプリが大人用の状況を書く
    await item().set({
      purchaseStatus: 'purchasePlan',
      childViewPurchaseStatus: 'notPurchased',
    });

    let writes = 0;
    for (let after = await item().get();
      !after.updateTime.isEqual(before.updateTime);
      after = await item().get()) {
      assert.ok(++writes < 3, 'the trigger keeps writing');
      const event = {data: {before, after}, params};
      before = after;
      await handler(event);
      // 再送
      await handler(event);
    }

    assert.equal(writes, 2);
    assert.deepEqual(before.data(), notPurchased);
  });
});
