const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {
  assertFails,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {doc, getDoc, setDoc} = require('firebase/firestore');
const {deleteApp, initializeApp} = require('firebase-admin/app');
const {FieldValue, getFirestore} = require('firebase-admin/firestore');
const {createItemWriteHandler} = require('../src/item-write');
const {createMemberRemovedHandler} = require('../src/purchase-cleanup');
const {
  createPurchaseNotificationHandler,
} = require('../src/purchase-notifications');

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';
const rootPath = path.resolve(__dirname, '..', '..');

let adminApp;
let db;
let testEnv;
let sent;

const purchaseRef = () => db.doc('groups/family/purchases/item');

/**
 * Applies a purchase write and runs the handler with its snapshots.
 * @param {Function} write purchase write
 */
const notify = async (write) => {
  const before = await purchaseRef().get();
  await write();
  const after = await purchaseRef().get();
  await createPurchaseNotificationHandler({
    db,
    messaging: {send: async (message) => sent.push(message)},
    logger: {error: assert.fail},
  })({
    id: `event-${sent.length}-${Date.now()}`,
    time: new Date().toISOString(),
    params: {groupId: 'family', purchaseId: 'item'},
    data: {before, after},
  });
};

const reserve = () => notify(
  () => purchaseRef().set({uid: 'father', surprise: false}),
);

const titles = () => sent.map((message) => message.notification.title);

describe('purchase notifications with Firestore', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId,
      firestore: {
        rules: fs.readFileSync(path.join(rootPath, 'firestore.rules'), 'utf8'),
      },
    });
    adminApp = initializeApp({projectId}, 'purchase-notifications-rules-test');
    db = getFirestore(adminApp);
  });

  after(async () => {
    await deleteApp(adminApp);
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    sent = [];
    await testEnv.clearFirestore();
    await db.doc('groups/family').set({
      ownerUid: 'mother',
      joinUids: ['mother', 'father', 'child'],
    });
    await db.doc('groups/family/items/item').set({name: 'bicycle'});
    for (const [uid, ageGroup] of [
      ['mother', 'adult'], ['father', 'adult'], ['child', 'child'],
    ]) {
      await db.doc(`groups/family/participants/${uid}`).set({ageGroup});
      await db.doc(`users/${uid}/fcmTokens/phone`).set({token: `${uid}-t`});
    }
  });

  const assertNoMessages = async () => assert.equal(
    (await db.collection('groups/family/messages').get()).size, 0);

  it('notifies each transition without writing messages', async () => {
    await reserve();
    await notify(() => purchaseRef().update({sentAt: new Date()}));
    await notify(() => purchaseRef().delete());

    assert.deepEqual(titles(), [
      '購入予定になりました',
      '購入済になりました',
      '購入予定が解除されました',
    ]);
    assert.deepEqual(
      sent.map(({token}) => token),
      ['mother-t', 'mother-t', 'mother-t'],
    );
    await assertNoMessages();

    const deliveries = await db.collection('messageNotificationDeliveries')
      .get();
    assert.equal(deliveries.size, 3);
    for (const uid of ['mother', 'child']) {
      const client = testEnv.authenticatedContext(uid).firestore();
      const record = doc(
        client, 'messageNotificationDeliveries', deliveries.docs[0].id);
      await assertFails(getDoc(record));
      await assertFails(setDoc(record, {status: 'sent'}));
    }
  });

  it('stays silent when the item is deleted', async () => {
    await reserve();
    sent = [];

    await db.doc('groups/family/items/item').delete();
    await notify(() => createItemWriteHandler({
      db,
      updateSuggestion: async () => {},
    })({
      params: {groupId: 'family', itemId: 'item'},
      data: {after: {exists: false}},
    }));

    assert.equal((await purchaseRef().get()).exists, false);
    assert.deepEqual(sent, []);
  });

  it('notifies a reservation released by leaving the group', async () => {
    await reserve();
    sent = [];
    const groupRef = db.doc('groups/family');
    const before = await groupRef.get();
    await groupRef.update({joinUids: FieldValue.arrayRemove('father')});
    const after = await groupRef.get();

    await notify(() => createMemberRemovedHandler({db})(
      {params: {groupId: 'family'}, data: {before, after}},
    ));

    assert.deepEqual(titles(), ['購入予定が解除されました']);
    assert.equal(sent[0].token, 'mother-t');
    await assertNoMessages();
  });
});
