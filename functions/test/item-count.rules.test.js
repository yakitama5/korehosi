const assert = require('node:assert/strict');
const {
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {deleteApp, initializeApp} = require('firebase-admin/app');
const {FieldValue, getFirestore} = require('firebase-admin/firestore');
const {
  createDeleteGroupHandler,
  createGroupDeletedHandler,
} = require('../src/delete-group');
const {createItemCountHandler, recountGroupItems} = require('../src/item-count');

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';
const logger = {log: () => {}, error: () => {}};

let adminApp;
let db;
let testEnv;

const created = {before: {exists: false}, after: {exists: true}};
const deleted = {before: {exists: true}, after: {exists: false}};
const edited = {before: {exists: true}, after: {exists: true}};

const deliver = (data, groupId = 'family') =>
  createItemCountHandler({db})({data, params: {groupId, itemId: 'item'}});

const addItems = (count, groupId = 'family') => Promise.all(
  Array.from({length: count}, (_, index) =>
    db.doc(`groups/${groupId}/items/${index}`).set({name: `${index}`})),
);

const itemCount = async (groupId = 'family') =>
  (await db.doc(`groups/${groupId}`).get()).data().itemCount;

describe('group item count', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({projectId});
    adminApp = initializeApp({projectId}, 'item-count-rules-test');
    db = getFirestore(adminApp);
  });

  after(async () => {
    await deleteApp(adminApp);
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
    await Promise.all([
      db.doc('groups/family').set({
        ownerUid: 'owner', joinUids: ['owner'], premium: false, itemCount: 0,
      }),
      // Onboarding creates the first group without a count.
      db.doc('groups/other').set({
        ownerUid: 'owner', joinUids: ['owner'], premium: false, itemCount: null,
      }),
    ]);
  });

  it('counts an addition once even if the event is delivered twice', async () => {
    await addItems(1);

    await deliver(created);
    await deliver(created);

    assert.equal(await itemCount(), 1);
  });

  it('ends up correct when a deletion is delivered before the addition', async () => {
    await addItems(3);
    await db.doc('groups/family/items/0').delete();

    await deliver(deleted);
    await deliver(created);
    await deliver(deleted);

    assert.equal(await itemCount(), 2);
  });

  it('ends up correct when additions are handled concurrently', async () => {
    await Promise.all(Array.from({length: 5}, async (_, index) => {
      await db.doc(`groups/family/items/${index}`).set({name: 'item'});
      await deliver(created);
    }));

    assert.equal(await itemCount(), 5);
  });

  it('keeps both groups correct after a move', async () => {
    await addItems(2);
    await deliver(created);

    await db.doc('groups/other/items/copied').set({name: 'copied'});
    await db.doc('groups/family/items/0').delete();
    await deliver(created, 'other');
    await deliver(deleted);

    assert.equal(await itemCount(), 1);
    assert.equal(await itemCount('other'), 1);
  });

  it('does not write on edits', async () => {
    await addItems(1);

    await deliver(edited);

    assert.equal(await itemCount(), 0);
  });

  it('never creates a deleted group again', async () => {
    await addItems(2);
    await createDeleteGroupHandler({db, fieldValue: FieldValue})(
      {auth: {uid: 'owner'}, data: {groupId: 'family'}},
    );

    await deliver(deleted);
    await createGroupDeletedHandler({db, fieldValue: FieldValue, logger})(
      {params: {groupId: 'family'}},
    );
    await deliver(deleted);
    await deliver(created);

    assert.equal((await db.doc('groups/family').get()).exists, false);
  });

  it('corrects existing groups only when applied, twice safely', async () => {
    await addItems(31);
    await db.doc('groups/other').update({premium: true});
    await addItems(30, 'other');
    const summary = {groups: 2, updated: 2, freeGroupsAtLimit: 1};

    assert.deepEqual(await recountGroupItems(db, {logger}), summary);
    assert.equal(await itemCount(), 0);

    const options = {dryRun: false, logger};
    assert.deepEqual(await recountGroupItems(db, options), summary);
    assert.equal(await itemCount(), 31);
    assert.equal(await itemCount('other'), 30);
    assert.deepEqual(
      await recountGroupItems(db, options),
      {...summary, updated: 0},
    );
  });

  it('returns the counts to 0 on reset', async () => {
    await db.doc('groups/family').update({itemCount: 31});

    const dryRun = await recountGroupItems(db, {reset: true, logger});
    assert.equal(dryRun.updated, 1);
    assert.equal(await itemCount(), 31);

    await recountGroupItems(db, {reset: true, dryRun: false, logger});
    assert.equal(await itemCount(), 0);
    assert.equal(await itemCount('other'), null);
  });
});
