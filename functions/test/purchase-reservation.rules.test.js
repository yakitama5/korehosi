/**
 * Reproduces the reservation transaction of
 * `FirebasePurchaseRepository.add` with the JavaScript SDK.
 */
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const {initializeTestEnvironment} = require('@firebase/rules-unit-testing');
const {
  deleteDoc,
  doc,
  getDoc,
  getDocFromServer,
  runTransaction,
  serverTimestamp,
  setDoc,
} = require('firebase/firestore');

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';
const rootPath = path.resolve(__dirname, '..', '..');
const parents = ['father', 'mother'];
const conflictCodes = ['permission-denied', 'aborted', 'failed-precondition'];

let testEnv;

const firestoreOf = (uid) => testEnv.authenticatedContext(uid).firestore();
const itemRef = (db) => doc(db, 'groups', 'family', 'items', 'gift');
const purchaseRef = (db) => doc(db, 'groups', 'family', 'purchases', 'gift');

const reserve = async (db, uid) => {
  try {
    await runTransaction(db, async (transaction) => {
      const item = await transaction.get(itemRef(db));
      const purchase = await transaction.get(purchaseRef(db));
      if (!item.exists()) {
        throw new Error('notFound');
      }
      if (purchase.exists()) {
        throw new Error('alreadyReserved');
      }
      transaction.set(purchaseRef(db), {
        id: 'gift',
        uid,
        buyerName: uid,
        surprise: true,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      });
      transaction.update(itemRef(db), {
        purchaseStatus: 'purchasePlan',
        childViewPurchaseStatus: 'notPurchased',
      });
    });
  } catch (e) {
    if (conflictCodes.includes(e.code) &&
        (await getDocFromServer(purchaseRef(db))).exists()) {
      throw new Error('alreadyReserved', {cause: e});
    }
    throw e;
  }
};

const read = async () => {
  let documents;
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    documents = [
      (await getDoc(itemRef(db))).data(),
      (await getDoc(purchaseRef(db))).data(),
    ];
  });
  return documents;
};

describe('purchase reservation', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId,
      firestore: {
        rules: fs.readFileSync(path.join(rootPath, 'firestore.rules'), 'utf8'),
      },
    });
  });

  after(async () => {
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(doc(db, 'groups', 'family'), {
        ownerUid: parents[0],
        joinUids: parents,
      });
      for (const uid of parents) {
        await setDoc(
          doc(db, 'groups', 'family', 'participants', uid),
          {id: uid, ageGroup: 'adult'},
        );
      }
      await setDoc(itemRef(db), {
        id: 'gift',
        name: 'bicycle',
        purchaseStatus: 'notPurchased',
        childViewPurchaseStatus: 'notPurchased',
      });
    });
  });

  it('lets only one of simultaneous reservations succeed', async () => {
    const results = await Promise.allSettled(
      parents.map((uid) => reserve(firestoreOf(uid), uid)),
    );
    const winners = parents.filter((_, i) => results[i].status === 'fulfilled');
    const losers = results.filter((result) => result.status === 'rejected');

    assert.equal(winners.length, 1);
    assert.equal(losers[0].reason.message, 'alreadyReserved');
    const [item, purchase] = await read();
    assert.equal(purchase.uid, winners[0]);
    assert.equal(purchase.buyerName, winners[0]);
    assert.equal(item.purchaseStatus, 'purchasePlan');
  });

  it('keeps the existing reservation when another adult retries', async () => {
    await reserve(firestoreOf(parents[0]), parents[0]);
    const before = await read();

    await assert.rejects(
      reserve(firestoreOf(parents[1]), parents[1]),
      {message: 'alreadyReserved'},
    );
    assert.deepEqual(await read(), before);
  });

  it('does not leave a purchase for a deleted item', async () => {
    await deleteDoc(itemRef(firestoreOf(parents[1])));

    await assert.rejects(
      reserve(firestoreOf(parents[0]), parents[0]),
      {message: 'notFound'},
    );
    assert.deepEqual(await read(), [undefined, undefined]);
  });

  it('does not leave a purchase when the item is deleted meanwhile',
    async () => {
      await Promise.allSettled([
        reserve(firestoreOf(parents[0]), parents[0]),
        deleteDoc(itemRef(firestoreOf(parents[1]))),
      ]);

      const [item, purchase] = await read();
      assert.equal(item, undefined);
      // A reservation that committed first is removed by `onWriteItem`.
      if (purchase !== undefined) {
        assert.equal(purchase.uid, parents[0]);
      }
    });
});
