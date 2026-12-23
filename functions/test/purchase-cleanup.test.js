const assert = require('node:assert/strict');
const {createMemberRemovedHandler} = require('../src/purchase-cleanup');

const group = (joinUids) => ({data: () => ({joinUids})});

const run = async (before, after) => {
  const queried = [];
  const db = {
    collection: () => ({
      where: (field, operator, uid) => ({
        get: async () => {
          queried.push(uid);
          return {docs: []};
        },
      }),
    }),
  };
  await createMemberRemovedHandler({db})({
    params: {groupId: 'family'},
    data: {before: group(before), after: group(after)},
  });
  return queried;
};

describe('member removed', () => {
  it('looks up only the users who left', async () => {
    assert.deepEqual(await run(['a', 'b', 'c'], ['a']), ['b', 'c']);
  });

  it('ignores updates that do not remove members', async () => {
    assert.deepEqual(await run(['a'], ['a', 'b']), []);
    assert.deepEqual(await run(['a'], ['a']), []);
  });

  it('does not touch a group without a member list', async () => {
    assert.deepEqual(await run(undefined, ['a']), []);
    assert.deepEqual(await run(['a'], undefined), []);
  });
});
