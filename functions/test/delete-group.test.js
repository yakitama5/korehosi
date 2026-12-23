const assert = require('node:assert/strict');
const {
  createDeleteGroupHandler,
  createGroupDeletedHandler,
} = require('../src/delete-group');

const fieldValue = {
  arrayRemove: (value) => ({arrayRemove: value}),
  serverTimestamp: () => 'now',
};

function setup({
  group = {ownerUid: 'owner', joinUids: ['owner', 'member', 'gone']},
  users = ['owner', 'member'],
  transactionError,
} = {}) {
  const documents = new Map(users.map((id) => [`users/${id}`, {}]));
  if (group) documents.set('groups/group', group);
  const writes = [];
  const ref = (path) => ({path});
  const snapshot = (path) => ({
    exists: documents.has(path),
    data: () => documents.get(path),
    ref: ref(path),
  });
  const db = {
    collection: (name) => ({
      doc: (id) => ref(`${name}/${id}`),
    }),
    runTransaction: async (callback) => {
      const pending = [];
      const result = await callback({
        get: async (document) => snapshot(document.path),
        update: (document, data) =>
          pending.push(['update', document.path, data]),
        set: (document, data) => pending.push(['set', document.path, data]),
        delete: (document) => pending.push(['delete', document.path]),
      });
      if (transactionError) throw transactionError;
      for (const [operation, path] of pending) {
        if (operation === 'delete') documents.delete(path);
      }
      writes.push(...pending);
      return result;
    },
  };
  return {handler: createDeleteGroupHandler({db, fieldValue}), writes};
}

const request = (uid = 'owner', data = {groupId: 'group'}) => ({
  auth: {uid},
  data,
});

describe('delete group', () => {
  it('rejects unauthenticated requests and invalid IDs', async () => {
    const {handler, writes} = setup();
    assert.deepEqual(await handler({data: {groupId: 'group'}}), {
      errorCode: 'not-auth',
    });
    for (const groupId of [undefined, 1, '', 'a/b']) {
      assert.deepEqual(await handler(request('owner', {groupId})), {
        errorCode: 'invalid-param',
      });
    }
    assert.deepEqual(writes, []);
  });

  it('rejects a member who is not the owner', async () => {
    const {handler, writes} = setup();
    assert.deepEqual(await handler(request('member')), {
      errorCode: 'not-owner',
    });
    assert.deepEqual(writes, []);
  });

  it('cleans up existing members, archives, and deletes', async () => {
    const {handler, writes} = setup();
    assert.deepEqual(await handler(request()), {});
    const removal = {joinGroupIds: {arrayRemove: 'group'}};
    assert.deepEqual(writes, [
      ['update', 'users/owner', removal],
      ['update', 'users/member', removal],
      ['set', '_dgroups/group', {
        ownerUid: 'owner',
        joinUids: ['owner', 'member', 'gone'],
        updatedAt: 'now',
      }],
      ['delete', 'groups/group'],
    ]);
  });

  it('skips member values that cannot be a document ID', async () => {
    const {handler, writes} = setup({
      group: {ownerUid: 'owner', joinUids: ['owner', 'a/b', '', 1]},
    });
    assert.deepEqual(await handler(request()), {});
    assert.deepEqual(
      writes.filter(([type]) => type === 'update').map(([, path]) => path),
      ['users/owner'],
    );
  });

  it('succeeds without writes when the group is already deleted', async () => {
    const {handler, writes} = setup();
    await handler(request());
    const count = writes.length;
    assert.deepEqual(await handler(request()), {});
    assert.equal(writes.length, count);
  });

  it('writes nothing when the transaction fails', async () => {
    const {handler, writes} = setup({transactionError: new Error('aborted')});
    await assert.rejects(handler(request()), /aborted/);
    assert.deepEqual(writes, []);
  });
});

describe('group deleted trigger', () => {
  function triggerSetup({recursiveDeleteError} = {}) {
    const updates = [];
    const deleted = [];
    const errors = [];
    const db = {
      collection: (name) => ({
        doc: (id) => ({path: `${name}/${id}`}),
        where: (...query) => ({query}),
      }),
      runTransaction: async (callback) => callback({
        get: async ({query}) => {
          assert.deepEqual(
            query, ['joinGroupIds', 'array-contains', 'group']);
          return {docs: [{ref: {path: 'users/member'}}]};
        },
        update: (ref, data) => updates.push([ref.path, data]),
      }),
      recursiveDelete: async (ref) => {
        if (recursiveDeleteError) throw recursiveDeleteError;
        deleted.push(ref.path);
      },
    };
    const handler = createGroupDeletedHandler({
      db,
      fieldValue,
      logger: {log: () => {}, error: (...args) => errors.push(args)},
    });
    return {handler, updates, deleted, errors};
  }

  it('removes memberships and subcollections', async () => {
    const {handler, updates, deleted} = triggerSetup();
    await handler({params: {groupId: 'group'}});
    assert.deepEqual(updates, [
      ['users/member', {joinGroupIds: {arrayRemove: 'group'}}],
    ]);
    assert.deepEqual(deleted, ['groups/group']);
  });

  it('logs and rethrows failures so the event is retried', async () => {
    const {handler, errors} = triggerSetup({
      recursiveDeleteError: new Error('unavailable'),
    });
    await assert.rejects(
      handler({params: {groupId: 'group'}}), /unavailable/);
    assert.equal(errors.length, 1);
  });
});
