// 使われなくなった商品画像の削除。
// イベントとスクリプトは予約するだけで、削除は猶予を置いた定期処理だけが行う。
// 消した画像は戻せず、旧アプリでは一覧も読めなくなるため、迷う場合は残す。
const {createHash} = require('node:crypto');

const JOBS = '_imageDeletionJobs';
// 古い編集画面やオフラインの保存が、外した画像を書き戻すことがある。
const GRACE_PERIOD_MS = 7 * 24 * 60 * 60 * 1000;
const PAGE_SIZE = 100;
// Storageのオブジェクト名の上限
const MAX_PATH_BYTES = 1024;
const ITEM_IMAGE_PATH = /^group\/[^/]+\/item\/[^/]+\/[^/]+$/;

// Firestoreのエラーコード
const NOT_FOUND = 5;
const ALREADY_EXISTS = 6;
const FAILED_PRECONDITION = 9;

/**
 * @param {Firestore} db Firestore instance
 * @param {string} path Storage object path
 * @return {DocumentReference} deletion job of the path
 */
const jobRef = (db, path) =>
  db.collection(JOBS).doc(createHash('sha256').update(path).digest('hex'));

/**
 * @param {DocumentSnapshot} snapshot item snapshot
 * @return {string[]} image paths of the item
 */
function imagePaths(snapshot) {
  const value = snapshot.exists ? snapshot.data().imagesPath : undefined;
  return Array.isArray(value) ?
    value.filter((path) => typeof path === 'string') : [];
}

/**
 * @param {string} reference path or URL saved in imagesPath
 * @return {string} last segment of the object path
 */
function fileName(reference) {
  let path = reference.split('?')[0];
  try {
    path = decodeURIComponent(path);
  } catch (decodeError) {
    // A path saved as it is can contain a bare percent sign.
    if (!(decodeError instanceof URIError)) {
      throw decodeError;
    }
  }
  return path.split('/').pop();
}

/**
 * Reserves the images removed from an item. Members can write any string to
 * imagesPath, so only objects under the item itself are accepted.
 * @param {Object} dependencies handler dependencies
 * @return {Function} Firestore item write handler
 */
function createItemImagesHandler({db, clock = () => new Date()}) {
  return async (event) => {
    const {groupId, itemId} = event.params;
    const prefix = `group/${groupId}/item/${itemId}/`;
    // An image saved again as a URL or with a leading slash is still in use.
    const remaining = new Set(imagePaths(event.data.after).map(fileName));
    const removed = [...new Set(imagePaths(event.data.before))].filter(
      (path) => !remaining.has(fileName(path)) && path.startsWith(prefix) &&
        ITEM_IMAGE_PATH.test(path) &&
        Buffer.byteLength(path) <= MAX_PATH_BYTES,
    );
    // Reserving again restarts the grace period.
    await Promise.all(removed.map((path) =>
      jobRef(db, path).set({path, requestedAt: clock()})));
  };
}

/**
 * Deletes the reserved images that no item of any group refers to.
 *
 * Firestore and Storage share no transaction, so an item can still start to
 * refer to an image between the check and the deletion. The grace period keeps
 * this from happening in practice.
 * @param {Object} dependencies handler dependencies
 * @return {Function} scheduled handler
 */
function createUnusedImagesHandler({
  db,
  getBucket,
  logger,
  clock = () => new Date(),
}) {
  const processJob = async (bucket, job) => {
    // Reserving again after the page was read restarts the grace period.
    const current = await job.ref.get();
    if (!current.exists || !current.updateTime.isEqual(job.updateTime)) {
      return 'skipped';
    }
    const {path} = job.data();
    // A failed check throws before anything is deleted.
    const references = await db.collectionGroup('items')
      .where('imagesPath', 'array-contains-any', [path, `/${path}`])
      .limit(1)
      .get();
    if (references.empty) {
      await bucket.file(path).delete({ignoreNotFound: true});
    }
    try {
      // Keeps a job that was reserved again while it was processed.
      await job.ref.delete({lastUpdateTime: job.updateTime});
    } catch (deleteError) {
      if (![NOT_FOUND, FAILED_PRECONDITION].includes(deleteError.code)) {
        throw deleteError;
      }
    }
    return references.empty ? 'deleted' : 'kept';
  };

  return async () => {
    const bucket = getBucket();
    const due = db.collection(JOBS)
      .where('requestedAt', '<=', new Date(clock() - GRACE_PERIOD_MS))
      .orderBy('requestedAt')
      .limit(PAGE_SIZE);
    const summary = {deleted: 0, kept: 0, skipped: 0, failed: 0};
    let page = await due.get();
    while (!page.empty) {
      for (const job of page.docs) {
        try {
          summary[await processJob(bucket, job)]++;
        } catch (jobError) {
          summary.failed++;
          // The error message can contain the path, so only the code is kept.
          logger.error(
            `Failed to delete an unused image: job=${job.id} ` +
            `code=${jobError.code}`);
        }
      }
      // A failed job stays at the head, so continue after the last one.
      page = await due.startAfter(page.docs[page.docs.length - 1]).get();
    }
    logger.log(`Unused images: ${JSON.stringify(summary)}`);
    if (summary.failed > 0) {
      throw new Error(`Failed to delete ${summary.failed} unused images`);
    }
  };
}

/**
 * Reserves the images that were left behind before the trigger existed.
 * Nothing is deleted here.
 * @param {Object} services Firestore instance and Storage bucket
 * @param {Object} options request options
 * @return {Promise<Object>} file counts
 */
async function requestUnusedImages(
  {db, bucket},
  {dryRun = true, logger = console, clock = () => new Date()} = {},
) {
  // Files are listed first, so an image saved during the run is not reported
  // as unused.
  const [files] = await bucket.getFiles({prefix: 'group/'});
  const usedNames = new Set();
  // The daily check cannot find URLs, so these are counted before applying.
  let nonCanonical = 0;
  // Any saved form of a reference counts, so only the file names are compared.
  for await (const item of db.collectionGroup('items')
    .select('imagesPath').stream()) {
    for (const reference of imagePaths(item)) {
      usedNames.add(fileName(reference));
      if (!ITEM_IMAGE_PATH.test(reference)) {
        nonCanonical++;
      }
    }
  }

  const summary = {
    files: files.length,
    used: 0,
    unknown: 0,
    alreadyRequested: 0,
    unused: 0,
    nonCanonical,
  };
  for (const {name} of files) {
    if (!ITEM_IMAGE_PATH.test(name)) {
      summary.unknown++;
    } else if (usedNames.has(fileName(name))) {
      summary.used++;
    } else if (dryRun) {
      const job = await jobRef(db, name).get();
      summary[job.exists ? 'alreadyRequested' : 'unused']++;
    } else {
      try {
        // create keeps the requestedAt of an existing job.
        await jobRef(db, name).create({path: name, requestedAt: clock()});
        summary.unused++;
      } catch (createError) {
        if (createError.code !== ALREADY_EXISTS) {
          throw createError;
        }
        summary.alreadyRequested++;
      }
    }
  }
  logger.log(`${dryRun ? 'DRY RUN' : 'APPLY'}: ${JSON.stringify(summary)}`);
  return summary;
}

module.exports = {
  createItemImagesHandler,
  createUnusedImagesHandler,
  requestUnusedImages,
};
