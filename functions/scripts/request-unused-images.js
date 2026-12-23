#!/usr/bin/env node

const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {getStorage} = require('firebase-admin/storage');
const {requestUnusedImages} = require('../src/unused-images');

const dryRun = !process.argv.includes('--apply');

/** Reserves unused images with application default credentials. */
async function main() {
  const app = initializeApp();
  const projectId = app.options.projectId ||
    process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT;
  if (!projectId) {
    throw new Error('Set GOOGLE_CLOUD_PROJECT');
  }
  const bucketName = `${projectId}.appspot.com`;
  console.log(`Project: ${projectId}`);
  console.log(`Bucket: ${bucketName}`);
  console.log(`Mode: ${dryRun ? 'dry-run' : 'apply'}`);
  await requestUnusedImages(
    {db: getFirestore(), bucket: getStorage().bucket(bucketName)},
    {dryRun},
  );
}

main().catch((requestError) => {
  console.error(requestError);
  process.exitCode = 1;
});
