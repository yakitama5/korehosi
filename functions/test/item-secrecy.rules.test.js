/**
 * Checks that nothing a child can read or be refused tells about a surprise,
 * and that previous apps keep working until the `items` rules are deployed.
 */
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {deleteApp, initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {
  collection,
  deleteDoc,
  doc,
  getCountFromServer,
  getDoc,
  getDocs,
  query,
  runTransaction,
  setDoc,
  updateDoc,
  where,
} = require('firebase/firestore');
const {createPurchaseWriteHandler} = require('../src/purchase-write');

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';
const rootPath = path.resolve(__dirname, '..', '..');
const rules = fs.readFileSync(path.join(rootPath, 'firestore.rules'), 'utf8');

const statuses = (purchaseStatus, child = purchaseStatus) => ({
  purchaseStatus,
  childViewPurchaseStatus: child,
});
const notPurchased = statuses('notPurchased');
// Written by previous apps for a surprise with a planned date.
const revealing = statuses('purchasePlan', 'notPurchased');

/**
 * Rules of step 3 of the release procedure, where `items` and `purchases` are
 * still those of the previous version.
 * @return {string} rules source
 */
const transitionalRules = () => ['items/{itemId}', 'purchases/{purchaseId}']
  .reduce((source, target) => {
    const start = source.indexOf(`match /${target} {`);
    const end = source.indexOf('\n      }\n', start);
    assert.ok(start >= 0 && end > start);
    const role = target.startsWith('items') ?
      'isGroupMember' : 'isAdultGroupMember';
    return source.slice(0, start) +
      `match /${target} {\n        allow read, write: if ${role}(groupId);` +
      source.slice(end);
  }, rules);

let testEnv;
let adminApp;
let db;

const firestoreOf = (uid) => testEnv.authenticatedContext(uid).firestore();
const groupOf = (uid) => doc(firestoreOf(uid), 'groups', 'family');
const itemOf = (uid, id = 'gift') => doc(groupOf(uid), 'items', id);
const itemsOf = (uid) => collection(groupOf(uid), 'items');

const seed = async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const group = doc(context.firestore(), 'groups', 'family');
    await setDoc(group, {ownerUid: 'adult', joinUids: ['adult', 'child']});
    for (const uid of ['adult', 'child']) {
      await setDoc(doc(group, 'participants', uid), {id: uid, ageGroup: uid});
    }
    await setDoc(doc(group, 'items', 'gift'), {name: 'a', ...notPurchased});
    await setDoc(doc(group, 'items', 'old'), {name: 'b', ...revealing});
    for (const name of ['buyerNames', '_ditems', 'wanterNames']) {
      await setDoc(doc(group, name, 'one'), {name: 'Parent'});
    }
  });
};

const setup = async (source) => {
  testEnv = await initializeTestEnvironment({
    projectId,
    firestore: {rules: source},
  });
};

describe('item secrecy', () => {
  before(async () => {
    await setup(rules);
    adminApp = initializeApp({projectId}, 'item-secrecy-rules-test');
    db = getFirestore(adminApp);
  });

  after(async () => {
    await deleteApp(adminApp);
    await testEnv.cleanup();
  });

  beforeEach(seed);

  it('lets only an adult get, list and count purchases', async () => {
    const reference = (uid) => doc(groupOf(uid), 'purchases', 'gift');
    const all = (uid) => collection(groupOf(uid), 'purchases');
    await assertSucceeds(
      setDoc(reference('adult'), {uid: 'adult', surprise: true}));

    await assertSucceeds(getDoc(reference('adult')));
    assert.equal((await getDocs(all('adult'))).size, 1);
    assert.equal(
      (await getCountFromServer(all('adult'))).data().count, 1);

    await assertFails(getDoc(reference('child')));
    // 予約のない商品でも、拒否のされ方は変わらない
    await assertFails(getDoc(doc(groupOf('child'), 'purchases', 'old')));
    await assertFails(getDocs(all('child')));
    await assertFails(getCountFromServer(all('child')));
  });

  it('gives a child the same results by either status field', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const group = doc(context.firestore(), 'groups', 'family');
      await deleteDoc(doc(group, 'items', 'old'));
    });
    // 旧アプリのサプライズ予約と、その同期
    await db.doc('groups/family/purchases/gift').set({surprise: true});
    await db.doc('groups/family/items/gift').update(revealing);
    await createPurchaseWriteHandler({db, updateSuggestion: async () => {}})(
      {params: {groupId: 'family', purchaseId: 'gift'}});

    const item = (await getDoc(itemOf('child'))).data();
    assert.deepEqual(item, {name: 'a', ...notPurchased});
    for (const [operator, value, count] of [
      ['==', 'purchasePlan', 0],
      ['in', ['purchasePlan', 'purchased'], 0],
      ['in', ['notPurchased', 'purchasePlan'], 1],
    ]) {
      for (const field of ['purchaseStatus', 'childViewPurchaseStatus']) {
        const target =
          query(itemsOf('child'), where(field, operator, value));
        assert.equal((await getDocs(target)).size, count);
        assert.equal(
          (await getCountFromServer(target)).data().count, count);
      }
    }
  });

  it('hides names and copies that could tell about a surprise', async () => {
    for (const name of ['buyerNames', '_ditems']) {
      await assertSucceeds(getDocs(collection(groupOf('adult'), name)));
      await assertSucceeds(getDoc(doc(groupOf('adult'), name, 'one')));
      await assertFails(getDocs(collection(groupOf('child'), name)));
      await assertFails(getDoc(doc(groupOf('child'), name, 'one')));
    }
    await assertSucceeds(getDocs(collection(groupOf('child'), 'wanterNames')));
  });

  for (const uid of ['adult', 'child']) {
    it(`rejects different statuses written by the ${uid}`, async () => {
      for (const data of [
        revealing,
        {purchaseStatus: 'purchasePlan'},
        {childViewPurchaseStatus: 'purchasePlan'},
      ]) {
        await assertFails(setDoc(itemOf(uid, 'new'), data));
        await assertFails(updateDoc(itemOf(uid), data));
      }
      await assertFails(updateDoc(itemOf(uid, 'old'),
        {childViewPurchaseStatus: 'purchased'}));

      await assertSucceeds(setDoc(itemOf(uid, 'new'), notPurchased));
      await assertSucceeds(
        updateDoc(itemOf(uid), statuses('purchasePlan')));
    });

    it(`lets the ${uid} edit an item not migrated yet`, async () => {
      await assertSucceeds(updateDoc(itemOf(uid, 'old'), {name: 'c'}));
      // 旧アプリは読んだ値のまま商品全体を書き戻す
      await assertSucceeds(
        setDoc(itemOf(uid, 'old'), {name: 'd', ...revealing}));
    });
  }

  for (const uid of ['adult', 'child']) {
    // 削除済みの商品の編集は、権限ではなく対象なしとして扱う (アプリが区別する)
    it(`tells the ${uid} that a deleted item is not found`, async () => {
      await assertSucceeds(deleteDoc(itemOf(uid)));
      await assert.rejects(
        updateDoc(itemOf(uid), {name: 'c'}), {code: 'not-found'});
    });
  }

  describe('previous apps before the items rules are deployed', () => {
    before(async () => {
      await testEnv.cleanup();
      await setup(transitionalRules());
    });

    after(async () => {
      await testEnv.cleanup();
      await setup(rules);
    });

    it('can list, add, edit and reserve', async () => {
      // 一覧 (大人は purchaseStatus、子どもは childViewPurchaseStatus)
      for (const [uid, field] of [
        ['adult', 'purchaseStatus'],
        ['child', 'childViewPurchaseStatus'],
      ]) {
        await assertSucceeds(getDocs(query(itemsOf(uid), where(
          field, 'in', ['notPurchased', 'purchasePlan']))));
      }
      for (const uid of ['adult', 'child']) {
        await assertSucceeds(setDoc(itemOf(uid, uid), notPurchased));
        await assertSucceeds(setDoc(itemOf(uid), {name: uid, ...revealing}));
      }

      // 予定日のあるサプライズ、ないサプライズ、通常の予約と解除
      const client = firestoreOf('adult');
      const gift = doc(client, 'groups', 'family', 'items', 'gift');
      const purchase = doc(client, 'groups', 'family', 'purchases', 'gift');
      for (const written of [
        revealing, notPurchased, statuses('purchasePlan'),
      ]) {
        await assertSucceeds(runTransaction(client, async (transaction) => {
          transaction.set(purchase, {uid: 'adult'});
          transaction.update(gift, written);
        }));
        await assertSucceeds(runTransaction(client, async (transaction) => {
          transaction.delete(purchase);
          transaction.update(gift, notPurchased);
        }));
      }
    });
  });
});
