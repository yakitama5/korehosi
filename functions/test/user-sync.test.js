const assert = require('node:assert/strict');
const {createUserSyncHandler, difference} = require('../src/user-sync');

const snapshot = (data) => ({exists: data != null, data: () => data});

const timestamp = {toMillis: () => 0};

const userData = (overrides = {}) => ({
  id: 'user',
  ageGroup: 'adult',
  name: 'name',
  createdAt: timestamp,
  updatedAt: timestamp,
  ...overrides,
});

function setup({groups = ['old', 'kept', 'new', 'a', 'b', 'group']} = {}) {
  const documents = new Map(
    groups.map((id) => [`groups/${id}`, {joinUids: ['user']}]),
  );
  const operations = [];
  const ref = (path) => ({path});
  const db = {
    collection: (name) => ({
      doc: (id) => ({
        ...ref(`${name}/${id}`),
        collection: (child) => ({
          doc: (childId) => ref(`${name}/${id}/${child}/${childId}`),
        }),
      }),
    }),
    runTransaction: async (callback) => callback({
      get: async (document) => snapshot(documents.get(document.path)),
      set: (document, data) => {
        documents.set(document.path, data);
        operations.push(['set', document.path, data]);
      },
      delete: (document) => {
        documents.delete(document.path);
        operations.push(['delete', document.path]);
      },
    }),
  };
  const warnings = [];
  return {
    documents,
    operations,
    warnings,
    handler: createUserSyncHandler({
      db,
      logger: {log: () => {}, warn: (message) => warnings.push(message)},
    }),
  };
}

function event({before, after, time}) {
  return {
    time,
    params: {userId: 'user'},
    data: {before: snapshot(before), after: snapshot(after)},
  };
}

describe('user sync', () => {
  it('writes nothing below a deleted group', async () => {
    const {handler, operations} = setup({groups: []});
    await handler(event({
      before: {id: 'user', joinGroupIds: ['gone']},
      after: userData({joinGroupIds: ['deleted']}),
      time: '2026-07-23T00:00:00Z',
    }));
    assert.deepEqual(operations, []);
  });

  it('copies only the listed fields to participants', async () => {
    const {documents, handler} = setup();
    await handler(event({
      before: null,
      after: userData({
        name: undefined,
        joinGroupIds: ['group'],
        secret: 'value',
      }),
      time: '2026-07-23T00:00:00Z',
    }));
    assert.deepEqual(documents.get('groups/group/participants/user'), {
      id: 'user',
      ageGroup: 'adult',
      name: null,
      createdAt: timestamp,
      updatedAt: timestamp,
      sourceUpdatedAt: new Date('2026-07-23T00:00:00Z'),
    });
  });

  const invalidData = {
    id: 'other',
    ageGroup: 'parent',
    name: 1,
    createdAt: '2026-01-01',
    updatedAt: undefined,
  };
  for (const [field, value] of Object.entries(invalidData)) {
    it(`writes nothing for an invalid ${field}`, async () => {
      const {documents, handler, operations, warnings} = setup();
      documents.set('groups/group/participants/user', {name: 'kept'});
      await handler(event({
        before: null,
        after: userData({[field]: value, joinGroupIds: ['group']}),
        time: '2026-07-23T00:00:00Z',
      }));
      assert.deepEqual(operations, []);
      assert.equal(warnings.length, 1);
      assert.ok(warnings[0].endsWith(`invalid ${field}`));
    });
  }

  it('writes nothing for a user who is not a group member', async () => {
    const {documents, handler, operations} = setup();
    documents.set('groups/group', {joinUids: ['other']});
    await handler(event({
      before: null,
      after: userData({joinGroupIds: ['group']}),
      time: '2026-07-23T00:00:00Z',
    }));
    assert.deepEqual(operations, []);
  });

  it('computes removed groups', () => {
    assert.deepEqual(difference(['a', 'b'], ['b', 'c']), ['a']);
  });

  it('awaits participant deletion and all current writes on update', async () => {
    const {handler, operations} = setup();
    await handler(event({
      before: {id: 'user', joinGroupIds: ['old', 'kept']},
      after: userData({joinGroupIds: ['kept', 'new']}),
      time: '2026-07-23T00:00:00Z',
    }));
    const participantOperations = operations
      .filter(([, path]) => path.includes('/participants/'))
      .map(([operation, path]) => `${operation}:${path}`);
    assert.deepEqual(new Set(participantOperations), new Set([
      'delete:groups/old/participants/user',
      'set:groups/kept/participants/user',
      'set:groups/new/participants/user',
    ]));
  });

  it('deletes participants from every group when the user is deleted', async () => {
    const {handler, operations} = setup();
    await handler(event({
      before: {id: 'user', joinGroupIds: ['a', 'b']},
      after: null,
      time: '2026-07-23T00:00:00Z',
    }));
    assert.deepEqual(
      operations.filter(([, path]) => path.includes('/participants/')),
      [
        ['delete', 'groups/a/participants/user'],
        ['delete', 'groups/b/participants/user'],
      ],
    );
  });

  it('ignores stale writes after a newer participant projection', async () => {
    const {documents, handler, operations} = setup();
    await handler(event({
      before: null,
      after: userData({name: 'new', joinGroupIds: ['group']}),
      time: '2026-07-23T02:00:00Z',
    }));
    const operationCount = operations.length;

    await handler(event({
      before: null,
      after: userData({name: 'old', joinGroupIds: ['group']}),
      time: '2026-07-23T01:00:00Z',
    }));

    assert.equal(operations.length, operationCount);
    assert.equal(
      documents.get('groups/group/participants/user').name,
      'new',
    );
  });

  it('keeps a newer deletion when an older write arrives later', async () => {
    const {documents, handler} = setup();
    await handler(event({
      before: {id: 'user', joinGroupIds: ['group']},
      after: null,
      time: '2026-07-23T02:00:00Z',
    }));
    await handler(event({
      before: null,
      after: userData({joinGroupIds: ['group']}),
      time: '2026-07-23T01:00:00Z',
    }));

    assert.equal(documents.has('groups/group/participants/user'), false);
  });
});
