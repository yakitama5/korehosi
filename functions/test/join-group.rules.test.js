const assert = require('node:assert/strict');
const {
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {deleteApp, initializeApp} = require('firebase-admin/app');
const {FieldValue, getFirestore} = require('firebase-admin/firestore');
const {createJoinGroupHandler} = require('../src/join-group');

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';
const maxGroupCount = 3;

let adminApp;
let db;
let testEnv;

const join = (uid, shareLinkId) => createJoinGroupHandler({
  db,
  remoteConfig: {
    getTemplate: async () => ({
      parameters: {
        max_group_count_by_free_plan: {
          defaultValue: {value: String(maxGroupCount)},
        },
      },
    }),
  },
  fieldValue: FieldValue,
})({auth: {uid}, data: {shareLinkId}});

const seedGroup = (groupId, joinUids = ['owner']) => Promise.all([
  db.doc(`groups/${groupId}`).set({ownerUid: 'owner', joinUids}),
  db.doc(`shareLinks/${groupId}-invite`).set({
    groupId,
    validDays: 3,
    createdAt: FieldValue.serverTimestamp(),
  }),
]);

const seedUser = (uid, joinGroupIds = []) =>
  db.doc(`users/${uid}`).set({id: uid, joinGroupIds});

const field = async (path, key) => (await db.doc(path).get()).data()[key];

describe('join group transaction', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({projectId});
    adminApp = initializeApp({projectId}, 'join-group-rules-test');
    db = getFirestore(adminApp);
  });

  after(async () => {
    await deleteApp(adminApp);
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
  });

  it('joins once when the same user sends concurrent requests', async () => {
    await Promise.all([seedGroup('family'), seedUser('user')]);

    const results = await Promise.all(
      Array.from({length: 4}, () => join('user', 'family-invite')),
    );

    assert.equal(results.filter((result) => !result.errorCode).length, 1);
    assert.equal(
      results.filter((result) => result.errorCode === 'joined-group').length,
      3,
    );
    assert.deepEqual(
      await field('groups/family', 'joinUids'),
      ['owner', 'user'],
    );
    assert.deepEqual(await field('users/user', 'joinGroupIds'), ['family']);
  });

  it('adds both users who join at the same time', async () => {
    await Promise.all([
      seedGroup('family'),
      seedUser('first'),
      seedUser('second'),
    ]);

    assert.deepEqual(await Promise.all([
      join('first', 'family-invite'),
      join('second', 'family-invite'),
    ]), [{}, {}]);
    assert.deepEqual(
      (await field('groups/family', 'joinUids')).sort(),
      ['first', 'owner', 'second'],
    );
  });

  it('keeps the limit when joining two groups at once', async () => {
    const joined = ['a', 'b'];
    await Promise.all([
      ...joined.map((id) => seedGroup(id, ['owner', 'user'])),
      seedGroup('c'),
      seedGroup('d'),
      seedUser('user', joined),
    ]);

    const results = await Promise.all([
      join('user', 'c-invite'),
      join('user', 'd-invite'),
    ]);

    assert.deepEqual(
      results.map((result) => result.errorCode || 'ok').sort(),
      ['ok', 'over-count'],
    );
    assert.equal(
      (await field('users/user', 'joinGroupIds')).length,
      maxGroupCount,
    );
  });
});
