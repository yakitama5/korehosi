const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {
  assertFails,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {deleteApp, initializeApp} = require('firebase-admin/app');
const {FieldValue, getFirestore} = require('firebase-admin/firestore');
const {getStorage} = require('firebase-admin/storage');
const {createGroupDeletedHandler} = require('../src/delete-group');
const {
  createItemImagesHandler,
  createUnusedImagesHandler,
  requestUnusedImages,
} = require('../src/unused-images');

const projectId = process.env.GCLOUD_PROJECT || 'demo-korehosi';
const day = 24 * 60 * 60 * 1000;
const removedAt = new Date('2026-12-01T00:00:00Z');
const due = new Date(removedAt.getTime() + 7 * day);

let adminApp;
let db;
let bucket;
let testEnv;
let logs;

const logger = {
  log: (message) => logs.push(message),
  error: (message) => logs.push(message),
};

const image = (name, itemId = 'item', groupId = 'family') =>
  `group/${groupId}/item/${itemId}/${name}`;

const upload = (...paths) => Promise.all(paths.map((path) =>
  bucket.file(path).save('image', {resumable: false})));

const exists = async (path) => (await bucket.file(path).exists())[0];

const itemRef = (itemId = 'item', groupId = 'family') =>
  db.doc(`groups/${groupId}/items/${itemId}`);

const jobs = async () =>
  (await db.collection('_imageDeletionJobs').get()).docs;

const reservedPaths = async () =>
  (await jobs()).map((job) => job.data().path).sort();

const snapshot = (data) => ({exists: data !== undefined, data: () => data});

const deliver = (
  before,
  after,
  {itemId = 'item', groupId = 'family', now = removedAt} = {},
) => createItemImagesHandler({db, clock: () => now})({
  data: {before: snapshot(before), after: snapshot(after)},
  params: {groupId, itemId},
});

const run = (now = due, dependencies = {}) => createUnusedImagesHandler({
  db,
  getBucket: () => bucket,
  logger,
  clock: () => now,
  ...dependencies,
})();

const item = (...imagesPath) => ({name: 'item', imagesPath});

/**
 * Removes the images from a saved item and delivers the event.
 * @param {string[]} removed removed paths
 * @param {string[]} kept remaining paths
 */
const removeImages = async (removed, kept = []) => {
  await itemRef().set(item(...kept));
  await deliver(item(...removed, ...kept), item(...kept));
};

describe('unused item images', () => {
  before(async () => {
    const rules = fs.readFileSync(
      path.resolve(__dirname, '..', '..', 'firestore.rules'), 'utf8');
    testEnv = await initializeTestEnvironment(
      {projectId, firestore: {rules}});
    const storageBucket = `${projectId}.appspot.com`;
    adminApp = initializeApp(
      {projectId, storageBucket}, 'unused-images-rules-test');
    db = getFirestore(adminApp);
    bucket = getStorage(adminApp).bucket();
  });

  after(async () => {
    await bucket.deleteFiles({prefix: 'group/'});
    await deleteApp(adminApp);
    await testEnv.cleanup();
  });

  beforeEach(async () => {
    logs = [];
    await testEnv.clearFirestore();
    await bucket.deleteFiles({prefix: 'group/'});
  });

  it('deletes only the removed image, however often it is delivered',
    async () => {
      await upload(image('a'), image('b'));
      await removeImages([image('a')], [image('b')]);
      await deliver(item(image('a'), image('b')), item(image('b')));
      assert.equal((await jobs()).length, 1);

      await run();

      assert.equal(await exists(image('a')), false);
      assert.equal(await exists(image('b')), true);
      assert.deepEqual(await reservedPaths(), []);

      // Delivered again after the deletion.
      await deliver(item(image('a'), image('b')), item(image('b')));
      await run(due);
      assert.equal(await exists(image('b')), true);
      assert.deepEqual(await reservedPaths(), []);
    });

  it('deletes every image of a deleted item', async () => {
    await upload(image('a'), image('b'));

    await deliver(item(image('a'), image('b')), undefined);
    await run();

    assert.equal(await exists(image('a')), false);
    assert.equal(await exists(image('b')), false);
  });

  it('deletes the images of a deleted group', async () => {
    await upload(image('a'), image('b', 'other'));
    await itemRef().set(item(image('a')));
    await itemRef('other').set(item(image('b', 'other')));
    const items = (await db.collection('groups/family/items').get()).docs;

    await createGroupDeletedHandler({db, fieldValue: FieldValue, logger})(
      {params: {groupId: 'family'}});
    for (const doc of items) {
      await deliver(doc.data(), undefined, {itemId: doc.id});
    }
    await run();

    assert.equal(await exists(image('a')), false);
    assert.equal(await exists(image('b', 'other')), false);
  });

  it('reserves nothing unless an image is removed', async () => {
    const saved = item(image('a'), image('b'));

    await deliver(saved, item(image('b'), image('a')));
    await deliver(saved, {...saved, name: 'renamed'});
    await deliver(undefined, item());
    await deliver(undefined, saved);
    await deliver({name: 'no image'}, undefined);

    assert.deepEqual(await reservedPaths(), []);
  });

  it('keeps an image until the grace period has passed', async () => {
    await upload(image('a'));
    await removeImages([image('a')]);

    await run(new Date(due.getTime() - 1));
    assert.equal(await exists(image('a')), true);
    assert.equal((await jobs()).length, 1);

    await run(due);
    assert.equal(await exists(image('a')), false);
  });

  it('keeps an image that a stale edit saved again', async () => {
    await upload(image('a'));
    await removeImages([image('a')]);
    await itemRef().set(item(image('a')));

    await run();

    assert.equal(await exists(image('a')), true);
    assert.deepEqual(await reservedPaths(), []);
  });

  it('keeps images that another item or group refers to', async () => {
    await upload(image('a'), image('copy', 'copied', 'other'), image('shared'));
    await itemRef('copied', 'other')
      .set(item(image('copy', 'copied', 'other')));
    await itemRef('stolen', 'other').set(item(image('shared')));

    // Moving an item deletes the source after the copy was saved.
    await deliver(item(image('a'), image('shared')), undefined);
    await run();

    assert.equal(await exists(image('a')), false);
    assert.equal(await exists(image('copy', 'copied', 'other')), true);
    assert.equal(await exists(image('shared')), true);
    assert.deepEqual(await reservedPaths(), []);
  });

  it('reserves only images of the item itself', async () => {
    await deliver(item(
      image('a', 'item', 'other'),
      image('a', 'other'),
      image(''),
      image('nested/a'),
      image('x'.repeat(1025)),
      `/${image('a')}`,
      'a',
      42,
      null,
    ), undefined);
    await deliver({imagesPath: image('a')}, undefined);

    assert.deepEqual(await reservedPaths(), []);
  });

  it('goes on after a failure and retries it next time', async () => {
    await upload(image('a'), image('b'));
    await removeImages([image('a')]);
    await deliver(item(image('b')), item(), {
      now: new Date(removedAt.getTime() + 1),
    });
    const failing = {
      file: (path) => path === image('a') ? {
        delete: async () => {
          throw new Error(`cannot delete ${path}`);
        },
      } : bucket.file(path),
    };
    const later = new Date(due.getTime() + day);

    await assert.rejects(run(later, {getBucket: () => failing}));

    assert.equal(await exists(image('a')), true);
    assert.equal(await exists(image('b')), false);
    assert.deepEqual(await reservedPaths(), [image('a')]);
    assert.ok(logs.every((message) => !message.includes(image('a'))));

    await run(later);
    assert.equal(await exists(image('a')), false);
    assert.deepEqual(await reservedPaths(), []);
  });

  it('deletes nothing if the references cannot be checked', async () => {
    await upload(image('a'));
    await removeImages([image('a')]);
    const withoutIndex = {
      collection: (path) => db.collection(path),
      collectionGroup: () => {
        throw new Error('The query requires an index');
      },
    };

    await assert.rejects(run(due, {db: withoutIndex}));

    assert.equal(await exists(image('a')), true);
    assert.deepEqual(await reservedPaths(), [image('a')]);
  });

  it('keeps an image saved again in another form', async () => {
    const url = 'https://firebasestorage.googleapis.com/v0/b/bucket/o/' +
      `${encodeURIComponent(image('a'))}?alt=media`;
    await deliver(item(image('a'), image('b')),
      item(url, `/${image('b')}`));
    assert.deepEqual(await reservedPaths(), []);

    // Another item refers to it with a leading slash.
    await upload(image('a'));
    await itemRef('copied').set(item(`/${image('a')}`));
    await deliver(item(image('a')), undefined);
    await run();

    assert.equal(await exists(image('a')), true);
  });

  it('skips a job reserved again after the page was read', async () => {
    await upload(image('a'), image('b'));
    await removeImages([image('a')]);
    await deliver(item(image('b')), item(), {
      now: new Date(removedAt.getTime() + 1),
    });
    // Reserves the second job again while the first one is processed.
    const reserving = {
      file: (file) => ({
        delete: async (options) => {
          if (file === image('a')) {
            await deliver(item(image('b')), item(), {now: due});
          }
          return bucket.file(file).delete(options);
        },
      }),
    };

    await run(new Date(due.getTime() + 1), {getBucket: () => reserving});

    assert.equal(await exists(image('a')), false);
    assert.equal(await exists(image('b')), true);
    assert.deepEqual(await reservedPaths(), [image('b')]);
  });

  it('does not let clients read or write the jobs', async () => {
    await removeImages([image('a')]);
    const [{id}] = await jobs();

    for (const context of [
      testEnv.unauthenticatedContext(),
      testEnv.authenticatedContext('owner'),
    ]) {
      const collection = context.firestore().collection('_imageDeletionJobs');
      await assertFails(collection.doc(id).get());
      await assertFails(collection.get());
      await assertFails(collection.doc('new').set({path: image('b')}));
      await assertFails(collection.doc(id).update({requestedAt: removedAt}));
      await assertFails(collection.doc(id).delete());
    }
  });

  it('keeps a job reserved again while it was processed', async () => {
    await upload(image('a'));
    await removeImages([image('a')]);
    const reserving = {
      file: (path) => ({
        delete: async (options) => {
          await deliver(item(image('a')), item(), {now: due});
          return bucket.file(path).delete(options);
        },
      }),
    };

    await run(due, {getBucket: () => reserving});

    assert.deepEqual(await reservedPaths(), [image('a')]);
  });

  it('processes more jobs than one page', async () => {
    const paths = Array.from({length: 201}, (_, index) => image(`${index}`));
    // Every job has the same time, and no file exists any more.
    await deliver(item(...paths), undefined);

    await run();

    assert.deepEqual(await reservedPaths(), []);
    assert.ok(logs.includes(
      'Unused images: {"deleted":201,"kept":0,"skipped":0,"failed":0}'));
  });

  describe('existing files', () => {
    const request = (options) =>
      requestUnusedImages({db, bucket}, {logger, ...options});

    beforeEach(async () => {
      await upload(
        image('used'),
        image('slash'),
        image('url'),
        image('unused'),
        'group/family/other',
      );
      await itemRef().set(item(
        image('used'),
        `/${image('slash')}`,
        'https://firebasestorage.googleapis.com/v0/b/bucket/o/' +
          `${encodeURIComponent(image('url'))}?alt=media&token=token`,
      ));
    });

    const counts = {
      files: 5, used: 3, unknown: 1, alreadyRequested: 0, unused: 1,
      nonCanonical: 2,
    };

    it('writes nothing in a dry run', async () => {
      assert.deepEqual(await request(), counts);
      assert.deepEqual(await reservedPaths(), []);
    });

    it('only reserves the unused images', async () => {
      assert.deepEqual(
        await request({dryRun: false, clock: () => removedAt}), counts);
      assert.deepEqual(await reservedPaths(), [image('unused')]);
      assert.equal(await exists(image('unused')), true);

      // Running again does not restart the grace period.
      assert.deepEqual(
        await request({dryRun: false, clock: () => due}),
        {...counts, unused: 0, alreadyRequested: 1},
      );

      await run();
      assert.equal(await exists(image('unused')), false);
      for (const path of [
        image('used'), image('slash'), image('url'), 'group/family/other',
      ]) {
        assert.equal(await exists(path), true, path);
      }
    });
  });
});
