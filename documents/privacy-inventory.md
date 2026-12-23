# プライバシー棚卸し

状態: 実装の棚卸し済み / ストア・ポリシー照合は未実施
対象Issue: #161
調査日: 2026-12-23
調査時commit: 9c5bcbe

## 範囲と確認方法

区分は次のとおり。

- **コード**: リポジトリで確認した事実。
- **資料**: 外部の公式資料。本文は取得できず(ネットワーク制限)、検索結果の抜粋で確認した(2026-12-23)。公開前に本文で再確認する。
- **未確認**: コンソール設定、実機の通信、ストア掲載、ポリシー本文、依存SDK内部の挙動。

略号: `FB/` = `packages/infrastructure/firebase/lib/src/`、`APP/` = `apps/app/lib/app/`。

## SDK一覧

Firebaseの依存は `packages/infrastructure/firebase/pubspec.yaml:10-21`。

「identity」はユーザーと結び付くか。「暗号化」は転送時/保存時。資料のFirebaseは [Privacy and Security in Firebase](https://firebase.google.com/support/privacy) を指す。

| SDK | データ種別 / 目的 | identity | 保持 / 削除 | 暗号化 | 共有先 / 根拠 |
|---|---|---|---|---|---|
| Firebase Auth | uid、匿名認証、Apple/Googleの認証情報(メール等) / 認証 | 関連 | 削除まで。削除後180日以内に消去。IPログは数週間(資料) | HTTPS / あり(資料) | Google。退会でアカウント削除 `functions/src/delete-user.js:11-21` |
| Cloud Firestore | 次章 / 機能提供 | 関連 | 次章 | HTTPS / あり([Firestore資料](https://firebase.google.com/docs/firestore/enterprise/server-side-encryption)) | Google |
| Cloud Storage | 商品画像 / 表示・共有 | group/item IDで関連 | 参照がなくなってから7日後以降に削除(後述) | HTTPS(資料) / 未確認 | Google。`FB/common/service/firebase_storage_service.dart:20-37` |
| Analytics | 画面のルートテンプレート(IDなし)、`documents/analytics-events.md` のイベント、login、sign_up、SDK自動収集 / 利用分析 | 端末識別子あり(詳細未確認)。`setUserId` 呼び出しなし | 保持期間はGA4管理画面次第(未確認) | 未確認 | Google。`packages/infrastructure/firebase/lib/src/user/service/firebase_analytics_service.dart` |
| Crashlytics | 例外、スタック、端末情報(例外の文字列にドキュメントのID等が入りうる) / 障害調査 | インストールUUID(資料) | 90日(資料) | HTTPS / あり(資料) | Google。`FB/common/initializer/initializer.dart:87-92` |
| Messaging (FCM) / fcm_config | 登録token、通知本文(ユーザー名・商品名) / 通知 | 関連 | Installation IDは削除APIまで(資料) | HTTPS(資料) / 未確認 | Google、APNs。`FB/common/initializer/initializer.dart:69` |
| Remote Config | 設定取得 / メンテナンス・版確認 | Installation ID(詳細未確認) | 未確認 | HTTPS(資料) / 未確認 | Google。取得失敗はCrashlyticsへ `FB/common/state/remote_config_provider.dart:17-29` |
| App Check | 端末証明(Play Integrity / DeviceCheck / Web reCAPTCHA v3) / 不正防止 | 端末 | 証明素材はApp Check側で保持しない。証明プロバイダの規約に従う(資料) | HTTPS(資料) / 未確認 | Google、Apple。`FB/common/initializer/initializer.dart:50-67` |
| Cloud Functions | 呼び出し、uid / 参加・退会・通知 | 関連 | IPは一時的(資料)。ログ保持は未確認 | HTTPS(資料) / 未確認 | Google。`functions/index.js` |
| Google Sign-In / Sign in with Apple | 認証情報 / ログイン | 関連 | 事業者の規約(未確認) | 未確認 | Google、Apple。`FB/common/initializer/initializer.dart:94-95` |
| Branch (flutter_branch_sdk) | 招待リンクURL(shareLinkId入り)、端末情報 / ディープリンク | 端末 | 未確認 | 未確認 | Branch。初期化はreleaseでSDKログ無効、属性レベル `FULL` (`packages/infrastructure/branch/lib/src/common/initializer/initializer.dart:7-13`) |
| RevenueCat (purchases_flutter) | 購入情報、Firebase uid / 課金 | 関連 (`Purchases.logIn(uid)`) | 未確認 | 未確認 | RevenueCat、各ストア。`packages/infrastructure/revenue_cat/lib/src/common/service/revenue_cat_app_in_purchase_service.dart:69-73`。dev・Webは初期化しない |
| 商品ページの読み取り (`http`) | 商品URLへ端末から直接アクセス / 商品名と画像URLの候補の取得。Cookie・利用者やアプリを識別する値は送らない。本文は1MiBまで | IP等が相手サイトに渡る | 相手サイト次第 | URL次第(httpも許可。端末内部やプライベートIPの指定は拒否) | 任意の第三者。`packages/infrastructure/url_metadata/lib/src/http_url_metadata_service.dart`、`APP/pages/item/components/item_edit_url_date_section.dart` |
| 他アプリから共有された内容 | URL・画像を端末内に一時保持（24時間、ログアウトで削除）。保存操作までは送信しない | 端末内 | アプリ専用領域（iOSは App Group） | 通信なし | 端末。`documents/adr/0001-external-share-receiving.md` |
| cached_network_image | 画像URLの取得と端末キャッシュ | 同上 | 端末内(期限はSDK既定、未確認) | 未確認 | Storage、外部サイトのサムネイル |

ストア申告の参考: [RevenueCat App Privacy](https://www.revenuecat.com/docs/platform-resources/apple-platform-resources/apple-app-privacy)、[Branch App Store](https://help.branch.io/developer-hub/docs/answering-the-app-store-connect-privacy-questions)、[Branch Play](https://help.branch.io/developer-hub/docs/answering-the-google-play-store-privacy-questions)、[Firebase Play](https://firebase.google.com/docs/android/play-data-disclosure)、[Firebase Apple](https://firebase.google.com/docs/ios/app-store-data-collection)(いずれも資料)。回答は設定に依存するため、そのまま転記しない。

## Firestore

出発点は `documents/dbdesign.md`。モデルは `FB/**/model/`。dbdesign.mdに無いものも含む。

| パス | 個人に関わる内容 |
|---|---|
| `users/{uid}` | name、ageGroup(子ども/大人)、joinGroupIds |
| `users/{uid}/fcmTokens/{token}` | token(ドキュメントIDにも使用) |
| `users/{uid}/notificationSettings/wishReminder` | timeZone、通知条件 |
| `groups/{g}` | name、ownerUid、joinUids、premium |
| `groups/{g}/participants/{uid}` | usersの複製(name、ageGroup) |
| `groups/{g}/participantSyncStates/{uid}` | 同期順序の時刻(退会後も残る) |
| `groups/{g}/items/{id}` | name、wanterName、urls、urlThumbnails、memo、imagesPath、wishDate |
| `groups/{g}/purchases/{id}` | buyerName、price、uid、memo、planDate、sentAt、surprise(大人のみ `firestore.rules:135-137`) |
| `groups/{g}/messages/{id}` | 通知の title(ユーザー名入り)、body(商品名)、path、uid (`packages/application/lib/src/item/usecase/item_usecase.dart:171-179`) |
| `groups/{g}/wanterNames`, `buyerNames` | 入力された人名の候補 (`buyerNames` の読み取りは大人のみ) |
| `shareLinks/{id}` | groupId、有効日数 |
| `messageNotificationDeliveries` | groupId、messageId または purchaseId、状態、時刻(IDはtoken由来の値を含む) `functions/src/push-delivery.js`, `purchase-notifications.js` |
| `wishReminderDeliveries` | userId、groupId、itemId `functions/src/wish-reminder.js:140-163` |
| `_userDeletionJobs/{uid}` | uid、状態。成功で削除、失敗は残る `functions/src/delete-user.js:11-21,133` |
| `_imageDeletionJobs/{sha256}` | 削除を予約した画像のパス(group/item IDを含む)、予約時刻。処理後に削除 `functions/src/unused-images.js` |
| `_dusers/{uid}`, `_dgroups/{g}` | 削除したユーザー/グループの複製 |

## Storage

- パスは `group/{g}/item/{i}/{uuid}` (`FB/item/repository/firebase_item_repository.dart:301`)。閲覧・削除権限はグループメンバー(`storage.rules`)。
- 取得は `getDownloadURL()`。このURLを知る者はRulesを経ずに読める可能性がある(未確認)。
- content typeは先頭バイトから判定し、判定できない場合は `image/png`(`FB/common/service/firebase_storage_service.dart`)。
- 画像は切り抜き後の内容を送り、切り抜き時にEXIF(位置情報など)を除く。共有で受けた画像(JPEG/PNG/WebP/HEIC)は、切り抜かない場合も向きを反映して再エンコードし、EXIFを除く。GIFはそのまま送る(メタデータも残る)。動くWebPとアニメーションPNGは静止画になる。端末での確認は未実施。

## 端末内

- SharedPreferences: 現在のグループID、FCMトークンと登録日時(ログアウト・退会で削除)、トークンの無効化が済んでいないかの記録、表示設定、レビュー依頼の記録(初回起動日時・操作回数・依頼日時と版。端末外へは送らない)(`packages/infrastructure/shared_preferences/lib/src/common/enum/preferences.dart`)。
- 画像キャッシュ(cached_network_image)、Firestoreのオフラインキャッシュ(SDK既定。アプリ側の設定・消去処理は検索で見つからない。実機は未確認)。
- Androidは `allowBackup="false"`(`apps/app/android/app/src/main/AndroidManifest.xml:29`)。iOSのバックアップ対象は未確認。

## 外部送信で注意する経路

1. screen_viewのscreenNameはルートテンプレートで、実IDは送らない(#164)。過去の版は実ID入りのパスを送っていた。
2. 招待URL(shareLinkId入り)を `canonicalUrl` としてBranchに渡す(`packages/application/lib/src/group/usecase/group_usecase.dart:214-227`、`packages/infrastructure/branch/lib/src/core/service/branch_deep_link_service.dart:17-27`)。
3. 商品URLを入力すると、保存前に端末がそのサイトへアクセスする。サムネイルURLは保存され、他メンバーの端末も外部サイトから画像を読む。
4. 通知本文にユーザー名と商品名が入り、FCM経由で配信される。
5. Web版の `page_location` はoriginとルートテンプレートを指定する。GA4の拡張計測(履歴の変更によるpage_view)は管理画面で無効にする必要がある(実際の送信内容は未確認)。

## ログ

| 出力 | 根拠 |
|---|---|
| 例外の文字列 | `packages/domain/lib/src/common/mixin/repository_mixin.dart:15,19` |
| FunctionsのgroupId・itemId・userId | `functions/index.js` の購入状況一括更新、`functions/src/notifications.js:79,91` |

アプリのログは `logger` 2.8.0の既定 `DevelopmentFilter` を使う(`packages/core/lib/src/util/logger.dart`)。同filterはassertが無効なreleaseビルドで全ログを出さない(パッケージソースで確認)。debug/profileの端末ログには残る。BranchのSDKログ、Cloud Loggingは対象外。

## 収集設定

収集と同意の方針は `documents/analytics-events.md` の「同意と環境」で定める。OS/地域別の同意の要否は #161 の人の確認事項。下の「最小化の提案」は未決定の提案で、現行の収集設定は変えていない。

- Crashlyticsはemulator利用時(`initializer.dart:43-48` で早期return)を除き記録する。
- `setAnalyticsCollectionEnabled` / `setCrashlyticsCollectionEnabled` の呼び出し、Manifest/Info.plistの収集無効化キーは検索で見つからない。
- `GoogleService-Info.plist` に `IS_ANALYTICS_ENABLED=false` がある(`apps/app/ios/prod/GoogleService-Info.plist:25-26`)。現行SDKで効くかは未確認。
- 独自の同意UIは見つからない。
- `apps/app/ios` に `PrivacyInfo.xcprivacy` は見つからない。SDK同梱のmanifestは未確認。

## 保持と削除

| 操作 | コードで確認した動作 | 残るもの |
|---|---|---|
| 退会 | 所有グループがあると中止。所属から除外し、participants削除、usersを `_dusers` へ複製して削除、Auth削除(`functions/src/delete-user.js:41-91`) | `_dusers`、`fcmTokens` などサブコレクション(親の削除では消えない)、items/purchases/messages内の名前、participantSyncStates、RevenueCat/Branch/Analytics側のデータ(削除呼び出しなし) |
| ログアウト | この端末の `fcmTokens` のドキュメントを削除し、FCMトークンを無効にする。通信できない場合は、次の起動時か前面復帰時に無効にする(`packages/application/lib/src/notification/usecase/notification_token_usecase.dart`) | 通信できなかった場合の `fcmTokens`(次の送信時にFunctionsが削除)。旧版のアプリでユーザーを切り替えた端末には前のユーザーの登録が残り、同じトークンのまま更新しても消せないため、前のユーザー宛の通知が届き得る |
| グループ削除 | `_dgroups` へ複製(`FB/group/repository/firebase_group_repository.dart:87-102`)、`v2OnDeleteGroup` が配下を再帰削除(`functions/index.js:147-162`) | `_dgroups`、shareLinks。Storage画像は下記の猶予後に削除 |
| 欲しい物削除 | itemとpurchaseを削除(`functions/src/item-write.js:11-17`) | messages、名前の候補。Storage画像は下記の猶予後に削除 |

- 画像の差し替え・ほしい物の削除・グループの削除で参照がなくなった画像は、Functionsが予約し、7日後以降の日次処理で削除する。別のほしい物が参照していれば残す。失敗時は翌日以降に再試行する(`functions/src/unused-images.js`)。本番への反映は未実施。
- アップロード後にitemの保存に失敗した画像はトリガーでは拾えない。反映前から残る画像と合わせて、`npm run request:unused-images` の再実行が必要。
- wanterNames/buyerNamesは追加のみで、個別の削除処理はない(`functions/src/name-suggestions.js`)。
- `_ditems` / `_dpurchases` / `_dmessages` / `_cpurchases` は参照定義(`FB/common/extension/collection_reference.dart:18-28`)とRulesの読み取り定義がある。現行コードに書き込み元は見つからない。過去版が書いた可能性と本番の残存は未確認。`_ditems` は以前の購入状況が残り得るため、読み取りは大人のみ (#187)。
- `_dusers`、`_dgroups`、配信記録の保持期限(TTL)はコードにも `firestore.indexes.json` にも定義がない。コンソール側のTTLは未確認。

## 最小化の提案(後続Issue案)

1. (対応済み、#164)Analyticsのscreen_viewをルートテンプレートに変える。
2. (対応済み、#164)token・招待URL・URI・通知タイトルのログを削除する。
3. (ログは対応済み)Branchの属性レベル `FULL` の必要性を見直す。
4. 退会時に `fcmTokens`、`notificationSettings` を削除する。`_dusers` / `_dgroups` は目的と保持期限を決める。
5. (対応済み、#190)Storage画像の削除(item削除・差し替え・グループ削除)。
6. 配信記録にTTLを設定する。
7. debugビルドではCrashlytics収集を止める(Analyticsのアプリからの送信は対応済み。SDKの自動収集は残る)。
8. 画像のEXIF除去(実装済み)を端末で確認する。

## 3者照合表

Issue #161には、調査時点で「Play Storeの表示は収集なし」との記載がある。本書では表示を再確認しておらず、誤りとも断定しない。ポリシーのリンクは `packages/application/lib/src/common/config/url_config.dart:9-11`。本文は取得できていない。

| データ種別 | 実装 | Play Data safety | App Store label | ポリシー | 差異 | 担当 | 更新日 |
|---|---|---|---|---|---|---|---|
| 氏名・表示名、ほしい人/購入者名 | 収集(Firestore) | 未確認 | 未確認 | 未確認 | | | |
| メールアドレス | Auth(Apple/Google連携時) | 未確認 | 未確認 | 未確認 | | | |
| 年齢区分(子ども/大人) | 収集 | 未確認 | 未確認 | 未確認 | | | |
| ユーザーID | uid、RevenueCatへも送信 | 未確認 | 未確認 | 未確認 | | | |
| 端末ID・token | FCM、Analytics、Branch | 未確認 | 未確認 | 未確認 | | | |
| 写真 | Storage | 未確認 | 未確認 | 未確認 | | | |
| 自由入力(商品名、memo、URL) | Firestore、通知 | 未確認 | 未確認 | 未確認 | | | |
| 購入情報・価格 | Firestore、RevenueCat | 未確認 | 未確認 | 未確認 | | | |
| アプリ操作 | Analytics | 未確認 | 未確認 | 未確認 | | | |
| クラッシュ・診断 | Crashlytics | 未確認 | 未確認 | 未確認 | | | |

## 更新記録

| 日付 | 内容 | 担当 |
|---|---|---|
| 2026-12-23 | 初版(実装列のみ) | |
| 2026-12-23 | 使われなくなった商品画像の削除(#190)を反映 | |

SDKの追加・削除、データ項目の追加時にこの表を更新する。未完了は、3者照合、最小化の実装、担当・更新日の記入。
