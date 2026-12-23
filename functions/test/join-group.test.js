const assert = require('node:assert/strict');
const {createJoinGroupHandler} = require('../src/join-group');

const snap = (data, createTime) => ({
  exists: data != null,
  data: () => data,
  createTime,
});

function setup(overrides = {}, {
  now = '2026-01-02T00:00:00Z',
  linkCreateTime,
} = {}) {
  const records = new Map([
    ['shareLinks/invite', snap({
      groupId: 'group',
      createdAt: {toDate: () => new Date('2026-01-01T00:00:00Z')},
      validDays: 3,
    })],
    ['groups/group', snap({joinUids: []})],
    ['users/user', snap({joinGroupIds: []})],
  ]);
  for (const [path, value] of Object.entries(overrides)) {
    records.set(path, snap(
      value,
      path === 'shareLinks/invite' ? linkCreateTime : undefined,
    ));
  }
  const updates = [];
  const transactionReads = [];
  const ref = (path) => ({path});
  const db = {
    collection: (collectionName) => ({
      doc: (id) => ({
        ...ref(`${collectionName}/${id}`),
        get: async () => records.get(`${collectionName}/${id}`) || snap(null),
      }),
    }),
    runTransaction: async (callback) => callback({
      get: async (document) => {
        transactionReads.push(document.path);
        return records.get(document.path) || snap(null);
      },
      update: (document, data) => updates.push([document.path, data]),
    }),
  };
  const handler = createJoinGroupHandler({
    db,
    remoteConfig: {
      getTemplate: async () => ({
        parameters: {
          max_group_count_by_free_plan: {defaultValue: {value: '5'}},
        },
      }),
    },
    fieldValue: {arrayUnion: (value) => ({arrayUnion: value})},
    now: () => new Date(now).getTime(),
  });
  return {handler, records, transactionReads, updates};
}

const request = (data = {shareLinkId: 'invite'}) => ({
  auth: {uid: 'user'},
  data,
});

describe('join group', () => {
  it('returns not-auth before accessing request data', async () => {
    const {handler} = setup();
    assert.deepEqual(await handler({data: {shareLinkId: 'invite'}}), {
      errorCode: 'not-auth',
    });
  });

  it('rejects invalid input and a missing share link', async () => {
    const {handler} = setup();
    assert.deepEqual(await handler(request({shareLinkId: 1})), {
      errorCode: 'invalid-param',
    });
    assert.deepEqual(await handler(request({shareLinkId: 'missing'})), {
      errorCode: 'invalid-param',
    });
  });

  it('rejects expired links without throwing', async () => {
    const {handler} = setup({'shareLinks/invite': {
      groupId: 'group',
      createdAt: new Date('2025-01-01T00:00:00Z'),
      validDays: 1,
    }});
    assert.deepEqual(await handler(request()), {errorCode: 'invalid-date'});
  });

  it('caps the validity period of stored links', async () => {
    const {handler, updates} = setup({'shareLinks/invite': {
      groupId: 'group',
      createdAt: new Date('2025-12-30T00:00:00Z'),
      validDays: 30,
    }});
    assert.deepEqual(await handler(request()), {errorCode: 'invalid-date'});
    assert.deepEqual(updates, []);
  });

  it('rejects links dated in the future beyond clock skew', async () => {
    const link = (createdAt) => ({'shareLinks/invite': {
      groupId: 'group',
      createdAt: new Date(createdAt),
      validDays: 3,
    }});
    const skewed = setup(link('2026-01-02T00:05:00Z'));
    assert.deepEqual(await skewed.handler(request()), {});
    const future = setup(link('2026-01-02T00:05:00.001Z'));
    assert.deepEqual(await future.handler(request()), {
      errorCode: 'invalid-param',
    });
    assert.deepEqual(future.updates, []);
  });

  it('expires a future-dated link based on when it was stored', async () => {
    const link = {'shareLinks/invite': {
      groupId: 'group',
      createdAt: new Date('2026-02-01T00:00:00Z'),
      validDays: 3,
    }};
    const stored = {
      toDate: () => new Date('2026-01-01T00:00:00Z'),
    };
    const later = setup(link, {
      now: '2026-02-02T00:00:00Z',
      linkCreateTime: stored,
    });
    assert.deepEqual(await later.handler(request()), {
      errorCode: 'invalid-date',
    });
    assert.deepEqual(later.updates, []);
  });

  it('rejects missing users and groups with stable error codes', async () => {
    const missingUser = setup({'users/user': null});
    assert.deepEqual(await missingUser.handler(request()), {
      errorCode: 'not-auth',
    });
    const missingGroup = setup({'groups/group': null});
    assert.deepEqual(await missingGroup.handler(request()), {
      errorCode: 'invalid-param',
    });
  });

  it('rejects existing membership and plan limit', async () => {
    const joined = setup({'groups/group': {joinUids: ['user']}});
    assert.deepEqual(await joined.handler(request()), {
      errorCode: 'joined-group',
    });
    const overCount = setup({
      'users/user': {joinGroupIds: ['1', '2', '3', '4', '5']},
      'groups/1': {},
      'groups/2': {},
      'groups/3': {},
      'groups/4': {},
      'groups/5': {},
    });
    assert.deepEqual(await overCount.handler(request()), {
      errorCode: 'over-count',
    });
  });

  it('ignores deleted group IDs when checking the plan limit', async () => {
    const stale = {
      'users/user': {joinGroupIds: ['1', '2', '3', '4', 'deleted']},
      'groups/1': {},
      'groups/2': {},
      'groups/3': {},
      'groups/4': {},
    };
    const {handler, updates} = setup(stale);
    assert.deepEqual(await handler(request()), {});
    assert.equal(updates.length, 2);

    const full = setup({...stale, 'groups/deleted': {}});
    assert.deepEqual(await full.handler(request()), {
      errorCode: 'over-count',
    });
    assert.deepEqual(full.updates, []);
  });

  it('does not look up IDs that cannot refer to a group', async () => {
    const {handler, transactionReads} = setup({
      'users/user': {joinGroupIds: ['1', '2', '3', 'a/b', '']},
    });
    assert.deepEqual(await handler(request()), {});
    assert.deepEqual(
      transactionReads.filter((path) => path.startsWith('groups/')).sort(),
      ['groups/1', 'groups/2', 'groups/3', 'groups/group'],
    );
  });

  it('returns success only after both transaction writes are queued', async () => {
    const {handler, transactionReads, updates} = setup();
    assert.deepEqual(await handler(request()), {});
    assert.equal(transactionReads[0], 'shareLinks/invite');
    assert.deepEqual(updates, [
      ['groups/group', {joinUids: {arrayUnion: 'user'}}],
      ['users/user', {joinGroupIds: {arrayUnion: 'group'}}],
    ]);
  });

  const createdAt = (offsetMs) => new Date(
    new Date('2026-01-01T00:00:00Z').getTime() + offsetMs,
  );
  const linkWith = (values) => ({'shareLinks/invite': {
    groupId: 'group',
    createdAt: createdAt(0),
    validDays: 1,
    ...values,
  }});
  const groupIds = (count) => Array.from(
    {length: count},
    (_, index) => `joined-${index}`,
  );
  const existingGroups = (count) => Object.fromEntries(
    groupIds(count).map((id) => [`groups/${id}`, {joinUids: ['user']}]),
  );

  // The handler's clock is exactly one day after createdAt(0).
  for (const [name, offsetMs, expected] of [
    ['1ms after expiry', -1, {errorCode: 'invalid-date'}],
    ['exactly at expiry', 0, {errorCode: 'invalid-date'}],
    ['1ms before expiry', 1, {}],
  ]) {
    it(`handles a link ${name}`, async () => {
      const {handler} = setup(linkWith({createdAt: createdAt(offsetMs)}));
      assert.deepEqual(await handler(request()), expected);
    });
  }

  it('treats a zero-day link as expired', async () => {
    const {handler} = setup(
      linkWith({createdAt: createdAt(24 * 60 * 60 * 1000), validDays: 0}),
    );
    assert.deepEqual(await handler(request()), {errorCode: 'invalid-date'});
  });

  it('allows joining until the plan limit is reached', async () => {
    const below = setup({
      ...existingGroups(4),
      'users/user': {joinGroupIds: groupIds(4)},
    });
    assert.deepEqual(await below.handler(request()), {});
    const reached = setup({
      ...existingGroups(5),
      'users/user': {joinGroupIds: groupIds(5)},
    });
    assert.deepEqual(await reached.handler(request()), {
      errorCode: 'over-count',
    });
    assert.deepEqual(reached.updates, []);
  });

  it('reports membership before the plan limit', async () => {
    const {handler} = setup({
      ...existingGroups(4),
      'groups/group': {joinUids: ['user']},
      'users/user': {joinGroupIds: [...groupIds(4), 'group']},
    });
    assert.deepEqual(await handler(request()), {errorCode: 'joined-group'});
  });

  it('writes only once when the same invite is used twice', async () => {
    const {handler, records, updates} = setup();
    const apply = () => {
      for (const [path, data] of updates) {
        const current = records.get(path).data();
        const [[key, {arrayUnion}]] = Object.entries(data);
        records.set(path, snap({
          ...current,
          [key]: [...new Set([...current[key], arrayUnion])],
        }));
      }
    };

    assert.deepEqual(await handler(request()), {});
    apply();
    assert.deepEqual(await handler(request()), {errorCode: 'joined-group'});
    assert.equal(updates.length, 2);
  });
});
