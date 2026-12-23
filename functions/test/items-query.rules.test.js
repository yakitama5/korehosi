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
  doc,
  getCountFromServer,
  getDocs,
  or,
  orderBy,
  query,
  setDoc,
  where,
} = require('firebase/firestore');

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';
const rootPath = path.resolve(__dirname, '..', '..');

const viewers = [
  ['adult', 'purchaseStatus'],
  ['child', 'childViewPurchaseStatus'],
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
        joinUids: viewers.map(([uid]) => uid),
      });
      for (const [uid] of viewers) {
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
    describe(`by the ${uid}`, () => {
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

  it('rejects a user outside the group', async () => {
    for (const filter of [named('Hanako'), unset()]) {
      const target = filtered('stranger', 'purchaseStatus', [filter]);

      await assertFails(getDocs(target));
      await assertFails(getCountFromServer(target));
    }
  });
});
