/**
 * Checks the meaning of the item list filters built by
 * `itemsSearchFilter` with the JavaScript SDK.
 *
 * The emulator does not detect missing composite indexes. The indexes are
 * checked statically by `firestore-indexes.test.js`.
 */
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const {
  assertFails,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  Timestamp,
  and,
  collection,
  deleteDoc,
  doc,
  documentId,
  getCountFromServer,
  getDoc,
  getDocs,
  limit,
  or,
  orderBy,
  query,
  setDoc,
  startAfter,
  where,
} = require('firebase/firestore');

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';
const rootPath = path.resolve(__dirname, '..', '..');

const viewers = [
  ['adult', 'childViewPurchaseStatus'],
  ['child', 'childViewPurchaseStatus'],
  // Previous apps search the other field as adults.
  ['adult', 'purchaseStatus'],
];
const statuses = ['notPurchased', 'purchasePlan'];

const items = {
  hanako1: {wanterName: 'Hanako', wishRank: 1, name: 'b', day: 1},
  hanako5: {wanterName: 'Hanako', wishRank: 5, name: 'a', day: 2},
  taro: {wanterName: 'Taro', wishRank: 3, name: 'c', day: 3},
  nullName: {wanterName: null, wishRank: 4, name: 'd', day: 4},
  emptyName: {wanterName: '', wishRank: 2, name: 'e', day: 5},
  noField: {wishRank: 3, name: 'f', day: 6},
  wideSpace: {wanterName: '山田　太郎', wishRank: 4, name: 'h', day: 8},
  narrowSpace: {wanterName: '山田 太郎', wishRank: 2, name: 'i', day: 9},
  bought: {
    wanterName: 'Hanako',
    wishRank: 3,
    name: 'g',
    day: 7,
    status: 'purchased',
  },
};

const named = (name) => where('wanterName', '==', name);
const unset = () => or(where('wanterName', '==', null), named(''));

let testEnv;

const itemsOf = (uid) =>
  collection(testEnv.authenticatedContext(uid).firestore(),
    'groups', 'family', 'items');

const filtered = (uid, statusField, filters, ...orders) => query(
  itemsOf(uid),
  and(where(statusField, 'in', statuses), ...filters),
  ...orders,
);

const ids = async (target) =>
  (await getDocs(target)).docs.map((snapshot) => snapshot.id);

describe('item list query', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId,
      firestore: {
        rules: fs.readFileSync(path.join(rootPath, 'firestore.rules'), 'utf8'),
      },
    });
    await testEnv.clearFirestore();
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(doc(db, 'groups', 'family'), {
        ownerUid: 'adult',
        joinUids: ['adult', 'child'],
      });
      for (const uid of ['adult', 'child']) {
        await setDoc(
          doc(db, 'groups', 'family', 'participants', uid),
          {id: uid, ageGroup: uid},
        );
      }
      for (const [id, {day, status, ...item}] of Object.entries(items)) {
        await setDoc(doc(db, 'groups', 'family', 'items', id), {
          ...item,
          createdAt: Timestamp.fromDate(new Date(2026, 0, day)),
          purchaseStatus: status || 'notPurchased',
          childViewPurchaseStatus: status || 'notPurchased',
        });
      }
    });
  });

  after(async () => {
    await testEnv.cleanup();
  });

  for (const [uid, statusField] of viewers) {
    describe(`by the ${uid} with ${statusField}`, () => {
      const search = (filters, ...orders) =>
        filtered(uid, statusField, filters, ...orders);

      it('matches the wanter name exactly', async () => {
        assert.deepEqual(
          (await ids(search([named('Hanako')]))).sort(),
          ['hanako1', 'hanako5'],
        );
        assert.deepEqual(await ids(search([named('Hana')])), []);
      });

      it('treats null and empty names as unset', async () => {
        // A document without the field is not matched.
        assert.deepEqual(
          (await ids(search([unset()]))).sort(),
          ['emptyName', 'nullName'],
        );
      });

      it('combines the wish rank', async () => {
        const rank = where('wishRank', '>=', 3);

        assert.deepEqual(
          await ids(search([rank, named('Hanako')])),
          ['hanako5'],
        );
        assert.deepEqual(await ids(search([rank, unset()])), ['nullName']);
      });

      it('matches either space between names with every status', async () => {
        const names = ['山田 太郎', '山田　太郎'];
        // 3 statuses x 2 names is within the limit of disjunctions.
        const target = query(
          itemsOf(uid),
          and(
            where(statusField, 'in', [...statuses, 'purchased']),
            where('wanterName', 'in', names),
          ),
          orderBy('createdAt', 'asc'),
        );

        assert.deepEqual(await ids(target), ['wideSpace', 'narrowSpace']);
        assert.equal((await getCountFromServer(target)).data().count, 2);
      });

      it('combines the wanter, the wish rank and an order', async () => {
        const rank = where('wishRank', '>=', 1);
        const target = search(
          [rank, named('Hanako')],
          orderBy('name', 'asc'),
          orderBy('wishRank', 'asc'),
        );

        assert.deepEqual(await ids(target), ['hanako5', 'hanako1']);
      });

      it('supports every order', async () => {
        const cases = [
          ['createdAt', ['hanako1', 'hanako5']],
          ['name', ['hanako5', 'hanako1']],
          ['wishRank', ['hanako1', 'hanako5']],
        ];
        for (const [field, ascending] of cases) {
          assert.deepEqual(
            await ids(search([named('Hanako')], orderBy(field, 'asc'))),
            ascending,
          );
          assert.deepEqual(
            await ids(search([named('Hanako')], orderBy(field, 'desc'))),
            [...ascending].reverse(),
          );
        }
        // The wish date order is sorted by the app.
        assert.equal((await ids(search([named('Hanako')]))).length, 2);
      });

      it('counts the matched items', async () => {
        for (const [filter, count] of [[named('Hanako'), 2], [unset(), 2]]) {
          const snapshot = await getCountFromServer(search([filter]));

          assert.equal(snapshot.data().count, count);
        }
      });
    });
  }

  describe('paging', () => {
    // Many items share a value, so only the document ID separates them.
    const ids47 = Array.from({length: 47}, (_, i) => `p${100 + i}`);
    const pageSize = 10;

    before(async () => {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        const db = context.firestore();
        for (const [i, id] of ids47.entries()) {
          await setDoc(doc(db, 'groups', 'family', 'items', id), {
            wanterName: ['Page', 'Page', null, ''][i % 4],
            wishRank: (i % 3) + 1,
            name: `n${i % 5}`,
            createdAt: Timestamp.fromDate(new Date(2026, 1, (i % 4) + 1)),
            purchaseStatus: 'purchasePlan',
            childViewPurchaseStatus: 'purchasePlan',
          });
          await setDoc(doc(db, 'groups', 'family', 'purchases', id), {
            price: i,
          });
        }
      });
    });

    const paged = async (filters, orders) => {
      const found = [];
      let last;
      for (;;) {
        const constraints = [...orders, limit(pageSize)];
        if (last) {
          constraints.push(startAfter(last));
        }
        const snapshot = await getDocs(
          filtered('adult', 'childViewPurchaseStatus', filters, ...constraints),
        );
        found.push(...snapshot.docs.map((d) => d.id));
        if (snapshot.size < pageSize) {
          return found;
        }
        last = snapshot.docs[snapshot.size - 1];
      }
    };

    it('reads the same items as a single query in every order', async () => {
      const rank = where('wishRank', '>=', 2);
      const filterCases = [[], [rank], [named('Page')], [rank, unset()]];
      for (const field of ['createdAt', 'name', 'wishRank']) {
        for (const direction of ['asc', 'desc']) {
          for (const filters of filterCases) {
            const orders = [orderBy(field, direction)];
            if (filters.includes(rank) && field !== 'wishRank') {
              orders.push(orderBy('wishRank', direction));
            }
            const all = await ids(
              filtered('adult', 'childViewPurchaseStatus', filters, ...orders),
            );

            assert.ok(all.length > pageSize);
            assert.deepEqual(await paged(filters, orders), all);
          }
        }
      }
    });

    it('continues after the cursor document is deleted', async () => {
      const orders = [orderBy('name', 'asc')];
      const target = (...extra) =>
        filtered('adult', 'childViewPurchaseStatus', [named('Page')], ...orders,
          ...extra);
      const all = await ids(target());
      const first = await getDocs(target(limit(pageSize)));
      const last = first.docs[pageSize - 1];
      const deleted = (await getDoc(last.ref)).data();
      const added = doc(itemsOf('adult'), 'p000');

      await deleteDoc(last.ref);
      await setDoc(added, {...deleted, name: 'n0'});
      const rest = await ids(target(startAfter(last)));

      assert.deepEqual(rest, all.slice(pageSize));
      await deleteDoc(added);
      await setDoc(last.ref, deleted);
    });

    it('lets only an adult member read purchases together', async () => {
      const purchasesOf = (uid) => query(
        collection(testEnv.authenticatedContext(uid).firestore(),
          'groups', 'family', 'purchases'),
        where(documentId(), 'in', [...ids47.slice(0, 29), 'missing']),
      );

      assert.equal((await getDocs(purchasesOf('adult'))).size, 29);
      await assertFails(getDocs(purchasesOf('child')));
      await assertFails(getDocs(purchasesOf('stranger')));
    });
  });

  it('rejects a user outside the group', async () => {
    for (const filter of [named('Hanako'), unset()]) {
      const target = filtered('stranger', 'childViewPurchaseStatus', [filter]);

      await assertFails(getDocs(target));
      await assertFails(getCountFromServer(target));
    }
  });
});
