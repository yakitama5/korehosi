#!/usr/bin/env node

const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {recountGroupItems} = require('../src/item-count');

const dryRun = !process.argv.includes('--apply');
const reset = process.argv.includes('--reset');

/** Corrects the item counts with application default credentials. */
async function main() {
  const app = initializeApp();
  const projectId = app.options.projectId ||
    process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT || 'unknown';
  console.log(`Project: ${projectId}`);
  console.log(`Mode: ${dryRun ? 'dry-run' : 'apply'}`);
  if (!dryRun && projectId === 'unknown') {
    throw new Error('Set GOOGLE_CLOUD_PROJECT before applying the correction');
  }
  await recountGroupItems(getFirestore(), {dryRun, reset});
}

main().catch((correctionError) => {
  console.error(correctionError);
  process.exitCode = 1;
});
