const assert = require('node:assert/strict');
const {
  createPurchaseNotificationHandler,
  purchaseNotificationContent,
  purchaseTransition,
} = require('../src/purchase-notifications');

const snapshot = (data) => ({exists: data != null, data: () => data});

const planned = {uid: 'actor', surprise: false};
const sent = {...planned, sentAt: 'date'};
const now = new Date('2026-07-23T00:00:00Z');

/**
 * @param {Object} options documents of the group
 * @return {Object} handler and the recorded sends
 */
function setup({
  group = {joinUids: ['actor', 'parent', 'child']},
  item = {name: 'bicycle'},
  purchase = planned,
  ages = {actor: 'adult', parent: 'adult', child: 'child'},
  tokens = {actor: ['actor-t'], parent: ['parent-t'], child: ['child-t']},
  send = async () => 'id',
  recordFailure = false,
} = {}) {
  const sent = [];
  const deleted = [];
  const logs = [];
  const deliveries = new Map();
  const documents = {
    'groups/g1': group,
    'groups/g1/items/i1': item,
    'groups/g1/purchases/i1': purchase,
  };
  for (const [uid, ageGroup] of Object.entries(ages)) {
    documents[`groups/g1/participants/${uid}`] = {ageGroup};
  }
  const docRef = (path) => ({
    path,
    get: async () => snapshot(documents[path]),
    collection: (name) => collectionRef(`${path}/${name}`),
    set: async (data, options) => {
      if (recordFailure && data.status === 'sent') {
        throw Object.assign(new Error('record'), {code: 'unavailable'});
      }
      deliveries.set(path, options && options.merge ?
        {...deliveries.get(path), ...data} : data);
    },
    delete: async () => deliveries.delete(path),
  });
  const collectionRef = (path) => ({
    doc: (id) => docRef(`${path}/${id}`),
    get: async () => {
      const uid = path.split('/')[1];
      return {docs: (tokens[uid] || []).map((token) => ({
        data: () => ({token}),
        ref: {delete: async () => deleted.push(`${uid}:${token}`)},
      }))};
    },
  });
  const db = {
    collection: collectionRef,
    runTransaction: async (callback) => callback({
      get: async (ref) => snapshot(deliveries.get(ref.path)),
      set: (ref, data) => deliveries.set(ref.path, data),
    }),
  };
  const handler = createPurchaseNotificationHandler({
    db,
    messaging: {send: async (message) => {
      sent.push(message);
      return send(message);
    }},
    logger: {error: (...args) => logs.push(args)},
    clock: () => now,
  });
  return {handler, sent, deleted, logs, deliveries};
}

const event = (before, after, {id = 'event', time = now} = {}) => ({
  id,
  time: time.toISOString(),
  params: {groupId: 'g1', purchaseId: 'i1'},
  data: {before: snapshot(before), after: snapshot(after)},
});

const tokensOf = (messages) => messages.map(({token}) => token);

describe('purchase notifications', () => {
  it('detects only changes of the status', () => {
    const statuses = [null, planned, sent];
    const names = [null, 'purchasePlan', 'purchased'];
    statuses.forEach((before, i) => statuses.forEach((after, j) => {
      const expected = i === j ? null : names[j] || 'notPurchased';
      assert.equal(
        purchaseTransition(snapshot(before), snapshot(after)),
        expected,
        `${i} to ${j}`,
      );
    }));
  });

  it('ignores changes that keep the status', async () => {
    const {handler, sent: messages} = setup();
    await handler(event(planned, {
      ...planned,
      price: 100,
      memo: 'memo',
      planDate: 'date',
      buyerName: 'name',
      surprise: true,
    }));
    assert.deepEqual(messages, []);
  });

  it('notifies only the other adult members', async () => {
    const {handler, sent: messages} = setup({
      group: {joinUids: ['actor', 'parent', 'child', 'unknown']},
      ages: {
        actor: 'adult',
        parent: 'adult',
        child: 'child',
        left: 'adult',
        stranger: 'adult',
      },
      tokens: {
        actor: ['actor-t'],
        parent: ['parent-t'],
        child: ['child-t'],
        unknown: ['unknown-t'],
        left: ['left-t'],
        stranger: ['stranger-t'],
      },
    });
    await handler(event(null, planned));

    assert.deepEqual(tokensOf(messages), ['parent-t']);
    const [message] = messages;
    assert.deepEqual(message.notification, {
      title: '購入予定になりました',
      body: 'bicycle',
    });
    assert.deepEqual(message.data, {groupId: 'g1', path: '/items/item/i1'});
    assert.equal(message.android.notification.click_action, undefined);
    const tag = message.android.notification.tag;
    assert.equal(message.apns.headers['apns-collapse-id'], tag);
    assert.ok(tag.length <= 64);
  });

  it('does not send to a device shared with a child', async () => {
    const {handler, sent: messages} = setup({
      tokens: {parent: ['shared'], child: ['shared']},
    });
    await handler(event(null, planned));
    assert.deepEqual(messages, []);
  });

  it('does not send to a device shared with the actor', async () => {
    const {handler, sent: messages} = setup({
      tokens: {actor: ['shared'], parent: ['shared']},
    });
    await handler(event(null, planned));
    assert.deepEqual(messages, []);
  });

  it('sends once to a device shared by two adults', async () => {
    const {handler, sent: messages} = setup({
      group: {joinUids: ['actor', 'parent', 'other']},
      ages: {parent: 'adult', other: 'adult'},
      tokens: {parent: ['shared'], other: ['shared']},
    });
    await handler(event(null, planned));
    assert.deepEqual(tokensOf(messages), ['shared']);
  });

  it('uses the actor of a released purchase', async () => {
    const {handler, sent: messages} = setup({
      group: {joinUids: ['parent']},
      purchase: null,
    });
    // 脱退した人の予約の解除
    await handler(event(planned, null));
    assert.deepEqual(messages.map((m) => m.notification.title), [
      '購入予定が解除されました',
    ]);
  });

  for (const [name, before, after, current] of [
    ['surprise', null, {surprise: true}, {surprise: true}],
    ['surprise before only', {surprise: true}, {...sent, surprise: false},
      {...sent, surprise: false}],
    ['surprise turned on later', null, planned, {surprise: true}],
    ['missing surprise', null, {}, {}],
    ['released surprise', {surprise: true}, null, null],
  ]) {
    it(`reveals nothing: ${name}`, async () => {
      const details = {
        uid: 'actor',
        buyerName: 'buyer-name',
        price: 98765,
        memo: 'secret-memo',
      };
      const fill = (data) => data && {...details, ...data};
      const {handler, sent: messages} = setup({purchase: fill(current)});
      await handler(event(fill(before), fill(after)));

      assert.equal(messages.length, 1);
      assert.deepEqual(messages[0].notification, {
        title: 'ほしいものの状況が更新されました',
        body: 'アプリで確認してください',
      });
      const payload = JSON.stringify(messages[0]);
      for (const word of [
        'bicycle', '購入', 'サプライズ', 'purchase', 'buyer-name', '98765',
        'secret-memo',
      ]) {
        assert.ok(!payload.includes(word), word);
      }
    });
  }

  it('hides the wording of each status for a surprise', () => {
    const contents = ['purchasePlan', 'purchased', 'notPurchased'].map(
      (status) => purchaseNotificationContent(
        {status, surprise: true, itemName: 'bicycle'},
      ),
    );
    assert.deepEqual(contents[0], contents[1]);
    assert.deepEqual(contents[0], contents[2]);
  });

  it('sends once when the event is delivered again', async () => {
    const {handler, sent: messages} = setup();
    await handler(event(null, planned));
    await handler(event(null, planned));
    assert.equal(messages.length, 1);
  });

  it('retries only the device that failed', async () => {
    let fail = true;
    const {handler, sent: messages, logs} = setup({
      tokens: {parent: ['ok', 'flaky']},
      send: async ({token}) => {
        if (token === 'flaky' && fail) {
          fail = false;
          throw Object.assign(new Error('flaky'), {
            code: 'messaging/internal-error',
          });
        }
      },
    });
    await assert.rejects(handler(event(null, planned)));
    await handler(event(null, planned));

    assert.deepEqual(tokensOf(messages), ['ok', 'flaky', 'flaky']);
    // ログに本文やトークンを出さない
    assert.ok(!JSON.stringify(logs).includes('flaky'));
    assert.ok(!JSON.stringify(logs).includes('bicycle'));
  });

  it('does not send again when recording the delivery fails', async () => {
    const {handler, sent: messages} = setup({recordFailure: true});
    await handler(event(null, planned));
    await handler(event(null, planned));
    assert.equal(messages.length, 1);
  });

  it('removes every registration of an invalid token', async () => {
    const {handler, deleted} = setup({
      group: {joinUids: ['actor', 'parent', 'other']},
      ages: {parent: 'adult', other: 'adult'},
      tokens: {parent: ['gone'], other: ['gone']},
      send: async () => {
        throw Object.assign(new Error('gone'), {
          code: 'messaging/registration-token-not-registered',
        });
      },
    });
    await handler(event(null, planned));
    assert.deepEqual(deleted.sort(), ['other:gone', 'parent:gone']);
  });

  for (const [name, options, eventOptions] of [
    ['the item was deleted', {item: null}],
    ['the group was deleted', {group: null}],
    ['the status was changed again', {purchase: null}],
    ['someone else reserved it since', {purchase: {...planned, uid: 'parent'}}],
    ['the event is older than an hour', {},
      {time: new Date(now.getTime() - 61 * 60 * 1000)}],
  ]) {
    it(`sends nothing when ${name}`, async () => {
      const {handler, sent: messages} = setup(options);
      await handler(event(null, planned, eventOptions));
      assert.deepEqual(messages, []);
    });
  }
});
