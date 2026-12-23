# Firestore data migrations

`migrate-firestore-data.js` performs the one-time cleanup for historical
`purchasePlan;` item statuses and duplicate `buyerNames` / `wanterNames`.
Suggestion names are compared after NFKC normalization, trimming, whitespace
collapse, and lowercasing. The retained document uses the normalized name's
SHA-256 as its deterministic ID.

It also releases unfinished reservations (purchases without `sentAt`) made by
users who are no longer members of the group: the purchase is deleted and the
item becomes `notPurchased`. Purchased records are kept, and groups without a
`joinUids` array are not touched. Deploy the Functions before running it.

Finally it recalculates both status fields of every item from its purchase, so
that they hold only the status children may see. `syncedStatuses` is the number
of items that change. If any item fails, the command fails; run it again.

Use Application Default Credentials for the target Firebase project. The
command is a dry run unless `--apply` is explicitly supplied.

```sh
cd functions
GOOGLE_CLOUD_PROJECT=your-project-id npm run migrate:data
GOOGLE_CLOUD_PROJECT=your-project-id npm run migrate:data:apply
```

Always review the project ID, mode, and operation counts from the dry run
before applying. Only counts are printed. Re-running the apply command is safe:
status corrections, deterministic suggestion writes, reservation releases and
status recalculations are idempotent.

## Group item counts

`recount-group-items.js` stores the actual number of items in `itemCount` of
every group. It makes the 30-item limit take effect, so run it only as
described in
[release-1.2.0-deploy.md](../../documents/release-1.2.0-deploy.md), after
`v2OnItemCountChanged` is deployed.

```sh
cd functions
GOOGLE_CLOUD_PROJECT=your-project-id npm run recount:items
GOOGLE_CLOUD_PROJECT=your-project-id npm run recount:items:apply
```

`updated` is the number of groups whose count changes, and `freeGroupsAtLimit`
the number of groups without premium that have 30 items or more. Re-running is
safe. Adding `-- --reset` returns the counts to 0 instead; delete
`v2OnItemCountChanged` first.

## Unused item images

`request-unused-images.js` reserves the images in Storage that no item refers
to, such as those left behind before `v2OnItemImagesRemoved` was deployed. It
only writes `_imageDeletionJobs`; `scheduledDeleteUnusedImages` checks the
references again and deletes the files seven days later or after. Delete the
job documents within that period to cancel.

```sh
cd functions
GOOGLE_CLOUD_PROJECT=your-project-id npm run request:unused-images
GOOGLE_CLOUD_PROJECT=your-project-id npm run request:unused-images:apply
```

The bucket is `<project ID>.appspot.com`. Only counts are printed: `unused` is
the number of files to reserve, and `unknown` the files under `group/` that are
not item images and are left alone. `nonCanonical` is the number of references
that are not saved as a plain object path, such as URLs. The dry run needs no
deployed function or index. Run it before deploying `v2OnItemImagesRemoved` and
`scheduledDeleteUnusedImages`. Unless it is 0, deploy neither of them and do not
apply, because the daily check cannot find those references. Re-running is safe and does not
restart the waiting period.
