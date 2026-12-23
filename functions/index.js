const {initializeApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {getFirestore, FieldValue} = require('firebase-admin/firestore');
const {getMessaging} = require('firebase-admin/messaging');
const {getRemoteConfig} = require('firebase-admin/remote-config');
const {getStorage} = require('firebase-admin/storage');
const {
  setGlobalOptions,
} = require('firebase-functions/v2');
const {
  onCall,
} = require('firebase-functions/v2/https');
const {
  onDocumentWritten,
  onDocumentDeleted,
  onDocumentCreated,
  onDocumentUpdated,
} = require('firebase-functions/v2/firestore');
const {
  log,
  error,
  warn,
} = require('firebase-functions/logger');
const {
  onSchedule,
} = require('firebase-functions/scheduler');
const {createDailyStatusHandler} = require('./src/purchase-status-sync');
const {createJoinGroupHandler} = require('./src/join-group');
const {createUserSyncHandler} = require('./src/user-sync');
const {createMessageHandler} = require('./src/notifications');
const {createSuggestionHandler} = require('./src/name-suggestions');
const {createWishReminderHandler} = require('./src/wish-reminder');
const {
  createDeleteUserHandler,
  createRetryUserDeletionsHandler,
} = require('./src/delete-user');
const {
  createDeleteGroupHandler,
  createGroupDeletedHandler,
} = require('./src/delete-group');
const {createItemWriteHandler} = require('./src/item-write');
const {createItemCountHandler} = require('./src/item-count');
const {createPurchaseWriteHandler} = require('./src/purchase-write');
const {createMemberRemovedHandler} = require('./src/purchase-cleanup');
const {
  createPurchaseNotificationHandler,
} = require('./src/purchase-notifications');
const {
  createItemImagesHandler,
  createUnusedImagesHandler,
} = require('./src/unused-images');

initializeApp();
const tokyoTimeZone = 'Asia/Tokyo';

// 処理内のTimeZone指定
process.env.TZ = tokyoTimeZone;

// グローバルオプションの設定
setGlobalOptions({
  region: 'asia-northeast1',
});

const db = getFirestore();
const remoteConfig = getRemoteConfig();
const logger = {log, error, warn};

const joinGroup = createJoinGroupHandler({
  db,
  remoteConfig,
  fieldValue: FieldValue,
});
const syncUser = createUserSyncHandler({db, logger});
const sendMessageNotifications = createMessageHandler({
  db,
  messaging: getMessaging(),
  logger,
});
const updateBuyerSuggestion = createSuggestionHandler({
  db,
  collectionName: 'buyerNames',
  fieldName: 'buyerName',
});
const updateWanterSuggestion = createSuggestionHandler({
  db,
  collectionName: 'wanterNames',
  fieldName: 'wanterName',
});
const handlePurchaseWrite = createPurchaseWriteHandler({
  db,
  updateSuggestion: updateBuyerSuggestion,
});
const sendPurchaseNotifications = createPurchaseNotificationHandler({
  db,
  messaging: getMessaging(),
  logger,
});
const releaseReservations = createMemberRemovedHandler({db});
const handleItemWrite = createItemWriteHandler({
  db,
  updateSuggestion: updateWanterSuggestion,
});
const updateItemCount = createItemCountHandler({db});
const reserveRemovedImages = createItemImagesHandler({db});
const deleteUnusedImages = createUnusedImagesHandler({
  db,
  // バケットの設定は実行時にだけ読む。
  getBucket: () => getStorage().bucket(),
  logger,
});
const sendWishDateReminders = createWishReminderHandler({
  db,
  messaging: getMessaging(),
  logger,
});
const deleteUser = createDeleteUserHandler({
  db,
  auth: getAuth(),
  fieldValue: FieldValue,
});
const deleteGroup = createDeleteGroupHandler({db, fieldValue: FieldValue});
const handleGroupDeleted = createGroupDeletedHandler({
  db,
  fieldValue: FieldValue,
  logger,
});
const retryUserDeletions = createRetryUserDeletionsHandler({
  db,
  auth: getAuth(),
  logger,
});

// Create and Deploy Your First Cloud Functions
// https://firebase.google.com/docs/functions/write-firebase-functions

/**
 * 【呼び出し】
 * グループへの参加
 */
exports.v2JoinGroup = onCall(
  {
    enforceAppCheck: true,
  },
  joinGroup,
);

/**
 * 【呼び出し】
 * 認証済みユーザー本人のデータと認証情報を削除する.
 */
exports.v2DeleteUser = onCall(
  {
    enforceAppCheck: true,
  },
  deleteUser,
);

/**
 * 【呼び出し】
 * 所有者がグループを削除し、参加者の参加グループからも取り除く.
 */
exports.v2DeleteGroup = onCall(
  {
    enforceAppCheck: true,
  },
  deleteGroup,
);

/** Completes Authentication deletions left pending by transient failures. */
exports.scheduledRetryUserDeletions = onSchedule(
  'every 15 minutes',
  retryUserDeletions,
);


/**
 * 【監視処理】
 * ユーザー情報が変更された場合にグループ内情報へ反映させる.
 */
exports.v2OnWriteUser = onDocumentWritten(
  'users/{userId}',
  syncUser,
);

/**
 * 【監視処理】
 * グループが削除された場合に参加者の参加グループとグループ配下の情報を削除する.
 * 旧アプリはグループを直接削除するため、ここで後追いの整合を行う.
 */
exports.v2OnDeleteGroup = onDocumentDeleted(
  {
    document: 'groups/{groupId}',
    retry: true,
  },
  handleGroupDeleted,
);

/**
 * 【監視処理】
 * メンバーが脱退・退会した場合に未完了の購入予約を解除する.
 */
exports.v2OnUpdateGroup = onDocumentUpdated(
  {
    document: 'groups/{groupId}',
    retry: true,
  },
  releaseReservations,
);

/**
 * 【監視処理】
 * 通知メッセージが登録された場合、プッシュ通知を送る.
 */
exports.v2OnCreateMessage = onDocumentCreated(
  'groups/{groupId}/messages/{messageId}',
  sendMessageNotifications,
);

/**
 * 【監視処理】
 * 購入情報が変更された場合にサジェストと欲しいものの購入状況へ反映させる.
 */
exports.onWritePurchase = onDocumentWritten(
  'groups/{groupId}/purchases/{purchaseId}',
  handlePurchaseWrite,
);

/**
 * 【監視処理】
 * 購入状況が変わった場合、本人以外の大人へプッシュ通知を送る.
 * 送信の失敗で状況の反映を巻き込まないように、`onWritePurchase`とは分ける.
 */
exports.v2OnPurchaseStatusChanged = onDocumentWritten(
  {
    document: 'groups/{groupId}/purchases/{purchaseId}',
    retry: true,
  },
  sendPurchaseNotifications,
);

/**
 * 【監視処理】
 * ほしいものが変更された場合にグループ内情報のサジェストへ反映させる.
 * 旧アプリが書き戻した購入状況の訂正と、削除時の購入情報の削除も行う.
 */
exports.onWriteItem = onDocumentWritten(
  'groups/{groupId}/items/{itemId}',
  handleItemWrite,
);

/**
 * 【監視処理】
 * ほしいものが登録・削除された場合にグループの登録数へ反映させる.
 * 反映すると登録数の上限が効き始めるため、`onWriteItem`とは分けて配備する.
 * 前提と順番は documents/release-1.2.0-deploy.md を参照.
 */
exports.v2OnItemCountChanged = onDocumentWritten(
  {
    document: 'groups/{groupId}/items/{itemId}',
    retry: true,
  },
  updateItemCount,
);

/**
 * 【監視処理】
 * ほしいものから外れた画像の削除を予約する.
 */
exports.v2OnItemImagesRemoved = onDocumentWritten(
  {
    document: 'groups/{groupId}/items/{itemId}',
    retry: true,
  },
  reserveRemovedImages,
);

/**
 * 予約から7日が過ぎ、どのほしいものからも使われていない画像を削除する。
 */
exports.scheduledDeleteUnusedImages = onSchedule(
  {
    schedule: 'every day 03:00',
    timeZone: tokyoTimeZone,
    timeoutSeconds: 540,
  },
  deleteUnusedImages,
);

/**
 * Firestoreのitemsコレクションの購入状況(子どもに見せてよい値)を一括更新するスケジュール関数
 * 毎日0時0分に実行されます。
 * * ⚠️ Cron式のタイムゾーンに注意してください。
 * FirebaseのデフォルトではUTCですが、デプロイ時にタイムゾーンを設定できます。
 * (例: .timeZone('Asia/Tokyo'))
 */
exports.scheduledBatchUpdatePurchaseStatus = onSchedule(
  'every day 00:00',
  createDailyStatusHandler({db, logger}),
);

/**
 * Opt-inしたユーザーへ、ほしい日のリマインダーを重複なく配信する。
 */
exports.scheduledWishDateReminders = onSchedule(
  {
    schedule: 'every 1 hours',
    timeZone: tokyoTimeZone,
  },
  sendWishDateReminders,
);
