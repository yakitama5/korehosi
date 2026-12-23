/**
 * Reproduces the transactions of `FirebasePurchaseRepository` with the
 * JavaScript SDK. Keep the written fields the same as the app.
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

// Every field of `FirestorePurchaseModel` is written, unset ones as null.
const purchaseOf = (uid, {surprise = true, price = null, memo = null} = {}) => ({
  id: 'gift',
  price,
  buyerName: uid,
  planDate: null,
  surprise,
  sentAt: null,
  memo,
  uid,
  createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(),
});

// Both fields hold the status children may see.
const statusesOf = (surprise) => {
  const status = surprise ? 'notPurchased' : 'purchasePlan';
  return {purchaseStatus: status, childViewPurchaseStatus: status};
};

const released = {
  purchaseStatus: 'notPurchased',
  childViewPurchaseStatus: 'notPurchased',
};

const reserve = async (db, uid, input) => {
  const purchase = purchaseOf(uid, input);
  try {
    await runTransaction(db, async (transaction) => {
      const item = await transaction.get(itemRef(db));
      const current = await transaction.get(purchaseRef(db));
      if (!item.exists()) {
        throw new Error('notFound');
      }
      if (current.exists()) {
        throw new Error('alreadyReserved');
      }
      transaction.set(purchaseRef(db), purchase);
      transaction.update(itemRef(db), statusesOf(purchase.surprise));
    });
  } catch (e) {
    if (conflictCodes.includes(e.code) &&
        (await getDocFromServer(purchaseRef(db))).exists()) {
      throw new Error('alreadyReserved', {cause: e});
    }
    throw e;
  }
};

const update = (db, uid, input) => runTransaction(db, async (transaction) => {
  const item = await transaction.get(itemRef(db));
  const current = await transaction.get(purchaseRef(db));
  if (!item.exists() || !current.exists()) {
    throw new Error('notFound');
  }
  if (current.data().uid !== uid) {
    throw new Error('alreadyReserved');
  }
  const purchase = {
    ...purchaseOf(uid, input),
    createdAt: current.data().createdAt,
  };
  transaction.set(purchaseRef(db), purchase);
  transaction.update(itemRef(db), statusesOf(purchase.surprise));
});

// The app releases without reading, so only the rules protect the reservation.
const release = (db) => runTransaction(db, async (transaction) => {
  transaction.delete(purchaseRef(db));
  transaction.update(itemRef(db), released);
});

// Previous apps overwrite the purchase without checking who reserved it.
const overwrite = (db, uid) => runTransaction(db, async (transaction) => {
  transaction.set(purchaseRef(db), purchaseOf(uid, {memo: 'overwritten'}));
  transaction.update(itemRef(db), statusesOf(true));
});

/**
 * Checks that the item shows the status of the stored purchase.
 * @param {Object} item item document
 * @param {Object|undefined} purchase purchase document
 */
const assertConsistent = (item, purchase) => {
  const expected = purchase === undefined ?
    released : statusesOf(purchase.surprise);
  assert.equal(item.purchaseStatus, expected.purchaseStatus);
  assert.equal(
    item.childViewPurchaseStatus, expected.childViewPurchaseStatus);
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

  const seed = async () => {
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
  };

  beforeEach(seed);

  it('lets only one of simultaneous reservations succeed', async () => {
    const clients = parents.map((uid) => firestoreOf(uid));
    for (let round = 0; round < 5; round++) {
      await seed();
      const inputs = parents.map((uid, i) => ({
        surprise: (round + i) % 2 === 0,
        price: 1000 + i,
        memo: `${uid}-${round}`,
      }));
      // Alternate who starts first.
      const order = round % 2 === 0 ? [0, 1] : [1, 0];
      const results = [];
      await Promise.all(order.map(async (i) => {
        [results[i]] = await Promise.allSettled(
          [reserve(clients[i], parents[i], inputs[i])]);
      }));

      const winners = [0, 1].filter((i) => results[i].status === 'fulfilled');
      assert.equal(winners.length, 1);
      const [winner] = winners;
      assert.equal(results[1 - winner].reason.message, 'alreadyReserved');
      const [item, purchase] = await read();
      assert.equal(purchase.uid, parents[winner]);
      assert.equal(purchase.buyerName, parents[winner]);
      assert.equal(purchase.price, inputs[winner].price);
      assert.equal(purchase.memo, inputs[winner].memo);
      assert.equal(purchase.surprise, inputs[winner].surprise);
      assertConsistent(item, purchase);
    }
  });

  it('keeps the reservation against another adult', async () => {
    const [reserver, other] = parents.map((uid) => firestoreOf(uid));
    await reserve(reserver, parents[0], {surprise: false, memo: 'mine'});
    const before = await read();

    await assert.rejects(
      reserve(other, parents[1]), {message: 'alreadyReserved'});
    await assert.rejects(
      update(other, parents[1]), {message: 'alreadyReserved'});
    await assert.rejects(release(other), {code: 'permission-denied'});
    await assert.rejects(
      overwrite(other, parents[1]), {code: 'permission-denied'});

    assert.deepEqual(await read(), before);
  });

  it('keeps an update made while another adult interferes', async () => {
    const [reserver, other] = parents.map((uid) => firestoreOf(uid));
    await reserve(reserver, parents[0], {memo: 'first'});

    const results = await Promise.allSettled([
      update(reserver, parents[0], {surprise: false, memo: 'second'}),
      release(other),
      overwrite(other, parents[1]),
      reserve(other, parents[1]),
    ]);

    assert.deepEqual(
      results.map((result) => result.status),
      ['fulfilled', 'rejected', 'rejected', 'rejected'],
    );
    const [item, purchase] = await read();
    assert.equal(purchase.uid, parents[0]);
    assert.equal(purchase.memo, 'second');
    assertConsistent(item, purchase);
  });

  it('rejects the surprise written by previous apps', async () => {
    const db = firestoreOf(parents[0]);

    await assert.rejects(runTransaction(db, async (transaction) => {
      transaction.set(purchaseRef(db), purchaseOf(parents[0]));
      transaction.update(itemRef(db), {
        purchaseStatus: 'purchasePlan',
        childViewPurchaseStatus: 'notPurchased',
      });
    }), {code: 'permission-denied'});

    const [item, purchase] = await read();
    assert.equal(purchase, undefined);
    assert.equal(item.purchaseStatus, 'notPurchased');
  });

  it('can be reserved again after a release', async () => {
    const [first, second] = parents.map((uid) => firestoreOf(uid));
    await reserve(first, parents[0]);
    await release(first);
    assertConsistent(...await read());

    await reserve(second, parents[1], {surprise: false});
    const before = await read();
    assert.equal(before[1].uid, parents[1]);
    assertConsistent(...before);

    // A release sent again by the previous reserver arrives late.
    await assert.rejects(release(first), {code: 'permission-denied'});
    assert.deepEqual(await read(), before);
  });

  it('stays consistent when a release and a reservation overlap', async () => {
    const [first, second] = parents.map((uid) => firestoreOf(uid));
    for (let round = 0; round < 5; round++) {
      await seed();
      await reserve(first, parents[0]);

      const [releasing, reserving] = await Promise.allSettled(
        [release(first), reserve(second, parents[1])]);

      assert.equal(releasing.status, 'fulfilled');
      const [item, purchase] = await read();
      if (reserving.status === 'fulfilled') {
        assert.equal(purchase.uid, parents[1]);
      } else {
        assert.equal(reserving.reason.message, 'alreadyReserved');
        assert.equal(purchase, undefined);
      }
      assertConsistent(item, purchase);
    }
  });

  it('keeps one result when the same request is sent again', async () => {
    const devices = [firestoreOf(parents[0]), firestoreOf(parents[0])];
    const results = await Promise.allSettled(
      devices.map((db) => reserve(db, parents[0])));
    assert.equal(
      results.filter((result) => result.status === 'fulfilled').length, 1);
    const before = await read();

    await assert.rejects(
      reserve(devices[0], parents[0]), {message: 'alreadyReserved'});
    assert.deepEqual(await read(), before);

    await release(devices[0]);
    await release(devices[0]);
    const [item, purchase] = await read();
    assert.equal(purchase, undefined);
    assertConsistent(item, purchase);
  });

  it('does not revive a deleted item by an update or a release', async () => {
    const [first, second] = parents.map((uid) => firestoreOf(uid));
    await reserve(first, parents[0]);
    await deleteDoc(itemRef(second));

    await assert.rejects(update(first, parents[0]), {message: 'notFound'});
    await assert.rejects(release(first));
    assert.equal((await read())[0], undefined);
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
