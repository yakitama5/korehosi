const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const {indexes, fieldOverrides} = JSON.parse(fs.readFileSync(
  path.resolve(__dirname, '..', '..', 'firestore.indexes.json'),
  'utf8',
));

const statusFields = ['purchaseStatus', 'childViewPurchaseStatus'];
const directions = ['ASCENDING', 'DESCENDING'];

/**
 * Sort fields of every query of the item list. The wish date order is sorted
 * by the app, so it needs no index of its own.
 *
 * @return {string[][][]} Field and direction pairs after the filters.
 */
const sortFields = () => directions.flatMap((direction) => [
  ...['createdAt', 'name'].flatMap((field) => [
    [[field, direction]],
    // The wish rank filter adds an implicit order.
    [[field, direction], ['wishRank', direction]],
  ]),
  [['wishRank', direction]],
]);

/**
 * @return {string[]} Indexes required by the item list.
 */
const requiredIndexes = () => statusFields.flatMap((status) => [
  [],
  [['wanterName', 'ASCENDING']],
].flatMap((wanter) => sortFields().map((sort) => {
  const nameDirection = sort[sort.length - 1][1];
  return serialize([
    [status, 'ASCENDING'],
    ...wanter,
    ...sort,
    ['__name__', nameDirection],
  ]);
})));

const serialize = (fields) =>
  fields.map(([field, order]) => `${field} ${order}`).join(', ');

describe('firestore indexes', () => {
  const items = indexes
    .filter((index) => index.collectionGroup === 'items')
    .map((index) => serialize(
      index.fields.map((field) => [field.fieldPath, field.order]),
    ));

  it('covers every item list query', () => {
    const missing = requiredIndexes().filter((index) => !items.includes(index));

    assert.deepEqual(missing, []);
  });

  // エミュレーターは不足を検出しないため、内容を固定する。
  it('covers the image reference check of every group', () => {
    const override = fieldOverrides.find((field) =>
      field.collectionGroup === 'items' && field.fieldPath === 'imagesPath');

    // An override replaces the automatic indexes, so they are kept as well.
    assert.deepEqual(override.indexes, [
      {order: 'ASCENDING', queryScope: 'COLLECTION'},
      {order: 'DESCENDING', queryScope: 'COLLECTION'},
      {arrayConfig: 'CONTAINS', queryScope: 'COLLECTION'},
      {arrayConfig: 'CONTAINS', queryScope: 'COLLECTION_GROUP'},
    ]);
  });

  it('does not define an index twice', () => {
    const all = indexes.map((index) => JSON.stringify(index));

    assert.equal(new Set(all).size, all.length);
  });
});
