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

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';

let adminApp;
let db;
let testEnv;

const deleteGroup = () =>
  createDeleteGroupHandler({db, fieldValue: FieldValue});
const groupDeleted = () => createGroupDeletedHandler({
  db,
  fieldValue: FieldValue,
  logger: {log: () => {}, error: () => {}},
});

const seed = () => Promise.all([
  db.doc('groups/family').set({
    id: 'family',
    ownerUid: 'owner',
    joinUids: ['owner', 'member'],
  }),
  db.doc('users/owner').set({joinGroupIds: ['family', 'other']}),
  db.doc('users/member').set({joinGroupIds: ['family']}),
  db.doc('groups/family/items/item').set({name: 'bicycle'}),
  db.doc('groups/family/participants/member').set({id: 'member'}),
]);

const assertCleanedUp = async () => {
  const [group, owner, member, item, participant] = await Promise.all([
    db.doc('groups/family').get(),
    db.doc('users/owner').get(),
    db.doc('users/member').get(),
    db.doc('groups/family/items/item').get(),
    db.doc('groups/family/participants/member').get(),
  ]);
  assert.equal(group.exists, false);
  assert.deepEqual(owner.data().joinGroupIds, ['other']);
  assert.deepEqual(member.data().joinGroupIds, []);
  assert.equal(item.exists, false);
  assert.equal(participant.exists, false);
};

describe('delete group transaction', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({projectId});
    adminApp = initializeApp({projectId}, 'delete-group-rules-test');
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

  it('removes all members and archives the group, twice safely', async () => {
    const request = {auth: {uid: 'owner'}, data: {groupId: 'family'}};
    assert.deepEqual(await deleteGroup()(request), {});

    const archived = await db.doc('_dgroups/family').get();
    assert.deepEqual(archived.data().joinUids, ['owner', 'member']);
    assert.ok(archived.data().updatedAt);

    await groupDeleted()({params: {groupId: 'family'}});
    await assertCleanedUp();

    assert.deepEqual(await deleteGroup()(request), {});
    await groupDeleted()({params: {groupId: 'family'}});
    await assertCleanedUp();
  });

  it('repairs memberships after a previous app deletes a group', async () => {
    await db.doc('groups/family').delete();
    await groupDeleted()({params: {groupId: 'family'}});
    await assertCleanedUp();
    await groupDeleted()({params: {groupId: 'family'}});
    await assertCleanedUp();
  });
});
