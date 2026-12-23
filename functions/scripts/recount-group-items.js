#!/usr/bin/env node

const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {recountGroupItems} = require('../src/item-count');

const args = process.argv.slice(2);
const dryRun = !args.includes('--apply');
const reset = args.includes('--reset');

/** Corrects the item counts with application default credentials. */
async function main() {
  const unknown = args.filter((arg) => !['--apply', '--reset'].includes(arg));
  if (unknown.length > 0) {
    throw new Error(`Unknown arguments: ${unknown.join(' ')}`);
  }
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
