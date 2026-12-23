const assert = require('node:assert/strict');
const {
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {deleteApp, initializeApp} = require('firebase-admin/app');
const {FieldValue, getFirestore} = require('firebase-admin/firestore');
const {createDeleteUserHandler} = require('../src/delete-user');
const {migrateFirestoreData} = require('../src/firestore-migration');
const {createMemberRemovedHandler} = require('../src/purchase-cleanup');

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';
const planned = {
  purchaseStatus: 'purchasePlan',
  childViewPurchaseStatus: 'purchasePlan',
};

const sent = {
  purchaseStatus: 'purchased',
  childViewPurchaseStatus: 'purchased',
};

let adminApp;
let db;
let testEnv;

const seed = () => Promise.all([
  db.doc('users/leaver').set({
    id: 'leaver',
    ageGroup: 'adult',
    joinGroupIds: ['family'],
  }),
  db.doc('groups/family').set({
    ownerUid: 'owner',
    joinUids: ['owner', 'leaver'],
  }),
  db.doc('groups/family/items/planned').set(planned),
  db.doc('groups/family/purchases/planned').set({uid: 'leaver'}),
  db.doc('groups/family/items/sent').set(sent),
  db.doc('groups/family/purchases/sent').set({
    uid: 'leaver',
    sentAt: new Date(),
  }),
  db.doc('groups/family/items/other').set(planned),
  db.doc('groups/family/purchases/other').set({uid: 'owner'}),
]);

const update = async (action) => {
  const groupRef = db.doc('groups/family');
  const before = await groupRef.get();
  await action();
  const after = await groupRef.get();
  return {params: {groupId: 'family'}, data: {before, after}};
};

const leave = () => update(() => db.doc('groups/family')
  .update({joinUids: FieldValue.arrayRemove('leaver')}));

const data = async (path) => (await db.doc(path).get()).data();

const assertReleased = async () => {
  assert.equal(await data('groups/family/purchases/planned'), undefined);
  assert.deepEqual(await data('groups/family/items/planned'), {
    purchaseStatus: 'notPurchased',
    childViewPurchaseStatus: 'notPurchased',
  });
  assert.ok(await data('groups/family/purchases/sent'));
  assert.deepEqual(await data('groups/family/items/sent'), sent);
  assert.ok(await data('groups/family/purchases/other'));
  assert.deepEqual(await data('groups/family/items/other'), planned);
};

describe('reservation cleanup', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({projectId});
    adminApp = initializeApp({projectId}, 'purchase-cleanup-rules-test');
    db = getFirestore(adminApp);
  });

  after(async () => {
    await deleteApp(adminApp);
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
    await seed();
  });

  it('releases unfinished reservations of a leaver, twice safely', async () => {
    const event = await leave();

    await createMemberRemovedHandler({db})(event);
    await createMemberRemovedHandler({db})(event);

    await assertReleased();
  });

  it('releases reservations when the account is deleted', async () => {
    const event = await update(() => createDeleteUserHandler({
      db,
      auth: {deleteUser: async () => {}},
      fieldValue: FieldValue,
    })({auth: {uid: 'leaver'}}));

    await createMemberRemovedHandler({db})(event);

    await assertReleased();
  });

  it('keeps the reservation of a user who joined again', async () => {
    const event = await leave();
    await db.doc('groups/family')
      .update({joinUids: FieldValue.arrayUnion('leaver')});

    await createMemberRemovedHandler({db})(event);

    assert.ok(await data('groups/family/purchases/planned'));
    assert.deepEqual(await data('groups/family/items/planned'), planned);
  });

  it('releases orphaned reservations only when applied', async () => {
    await leave();
    const logger = {log: () => {}};

    const dryRun = await migrateFirestoreData(db, {logger});
    assert.equal(dryRun.releasedReservations, 1);
    assert.ok(await data('groups/family/purchases/planned'));

    const applied = await migrateFirestoreData(db, {dryRun: false, logger});
    assert.equal(applied.releasedReservations, 1);
    await assertReleased();
  });
});
