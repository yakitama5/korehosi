# 上限解除購入の `group.premium` 反映調査

<!-- cspell:words HMAC revenuecat -->

状態: 調査中(sandbox・本番の確認が未実施) / 対象Issue: #130 / 調査日: 2026-12-23 / 調査時commit: 9c5bcbe

## 結論

- このリポジトリ内に `group.premium` を `true` にする経路は見つからない。リポジトリ外のWebhook・拡張機能・手作業の有無は未確認のため、「本番で未反映」とは断定しない。
- さらに、30件上限の判定に使う `group.itemCount` を加算する処理もリポジトリ内に見つからない。本番でも加算されていなければ、上限は実質かからず、購入しても見た目の差は購入ボタンと王冠アイコンだけになる。
  - 追記: #185 で `v2OnItemCountChanged` と補正手順を用意した。本番への反映は #130 の確認後に行う([手順](release-1.2.0-deploy.md#登録数の上限を有効にする-130-の確認後))。
- 以下の「sandbox検証手順」で確認し、未反映を再現した場合に「別Issue案A」を起票する。

## コードで確定した事実

| # | 事実 | 根拠 |
|---|---|---|
| 1 | 購入後の処理は、グループ名を同じ値で `update` するだけ | `packages/application/lib/src/group/usecase/group_usecase.dart:136-167` |
| 2 | 購入は entitlement `premiumGroupPlan` が有効かをユーザー単位で確認する。groupId はRevenueCatに渡さない | `packages/infrastructure/revenue_cat/lib/src/common/service/revenue_cat_app_in_purchase_service.dart:14,53-65` |
| 3 | `familyWishList_once_premiumGroup_100` はOffering ID、`premiumGroups` はPackage ID(ストアの商品IDではない) | 同 `:8,11,44-47` |
| 4 | RevenueCatの `logIn` にはFirebaseのuidを渡す。対象は Web以外の prod のみ | 同 `:69-70`、`user_usecase.dart:36-37,205-215` |
| 5 | `restorePurchases` / `syncPurchases` の呼び出しはない | `packages` `apps` のgrep |
| 6 | dev flavorとWebは `Purchases.configure` をしない | `packages/infrastructure/revenue_cat/lib/src/common/initializer/initializer.dart:10-19` |
| 7 | 既存グループの `premium` はクライアントから更新できない(更新できるのは名前と本人の脱退だけ) | `firestore.rules:48-54,122-123`、`functions/test/firebase.rules.test.js:310` |
| 8 | `functions/` に premium / RevenueCat の処理はない | grep(テストの固定値を除く) |
| 9 | 成功表示は `update` が成功すれば出る。`premium` が変わったかは確認しない | 事実1、`apps/app/lib/app/pages/group/group_page.dart:161-166` |
| 10 | 購入ボタンは `premium != true` かつWeb以外で表示され続ける | 同 `:105-113` |
| 11 | 上限は `!premium && itemCount >= 30` のときだけかかる | `packages/application/lib/src/item/usecase/item_usecase.dart:345-357` |
| 12 | `itemCount` は追加時に 0 (`group_usecase.dart:68`)または未設定(サインアップ: `firebase_user_repository.dart:76-82`)。加算するコードはクライアントにもfunctionsにもなく、クライアント更新はRulesで拒否される | grep、`firestore.rules:122-123` |

取得済みの履歴はshallow(366コミット)で、過去に加算処理があったかは確認しきれない。

グループ作成と件数上限の Rules は厳格化が必要(別途対応)。

## 未確認

- ストアの商品種別(消耗型か非消耗型か)。Offering ID の `once` から買い切りと推測できるだけ。**最重要**: 復元の可否と、グループごとに何度も買えるかを左右する。
- RevenueCatダッシュボードのWebhook・Integration設定、Offeringと商品・entitlementの対応。
- Firebaseコンソールに、このリポジトリにないFunctionsや拡張機能があるか。
- 本番の `groups` に `premium: true` や `itemCount > 0` の文書があるか(あれば外部の書き込み元がある)。
- 購入の保留・キャンセル時の画面表示(`PurchasesErrorCode` を個別に扱うコードはない)。

## sandbox検証手順

dev flavorは課金を初期化しないため **prod flavor** で行う。書き込み先は本番Firebaseになるので、専用の試験アカウント(Firebase)と専用グループを使う。ストア側はiOSのSandboxアカウント(TestFlight等)と、Androidのライセンステスターを使う。

1. 事前: コンソールでFunctions一覧とRevenueCatのWebhook設定を記録する。
2. 試験ユーザー1でグループAを作る。試験ユーザー2でグループBを作り、招待リンクでユーザー1を参加させる。A・Bの `premium` と `itemCount` を記録する(以降の操作はユーザー1)。
3. Aで購入する。RevenueCatのcustomer(sandbox表示)で、uid・商品ID・商品種別・transaction IDを記録する。
4. 直後・5分後・1時間後に、A・Bの `premium` と画面表示を記録する。
5. Aに31件目を登録できるか確認する(`itemCount` を手で書き換えた場合は、その旨を記録する)。
6. Bで購入を試し、「購入済み」になるか再課金になるかを記録する。
7. 再インストールして同じアカウントでログインし、A・Bの状態を記録する。
8. 可能なら保留(Androidの保留テストカード、iOSのAsk to Buy)、キャンセル、返金を試す。
9. 後始末: 試験用の返金・取消、試験グループ・アカウントの削除(手で書き換えた値も戻すか文書ごと削除)。

## 状態定義(案)

反映はサーバーだけが `groups/{g}.premium` に書く。端末の購入結果では解放しない。

| 状態 | premium | 画面 | 次の状態 |
|---|---|---|---|
| 未購入 | false | 購入ボタン | 購入処理中 |
| 購入処理中 | false | ストアのシート・ローディング | 通知待ち / 保留 / キャンセル |
| 保留(Android pending, Ask to Buy) | false | 「承認待ち」。再購入させない | 通知待ち / キャンセル |
| キャンセル | false | 元の画面(エラー扱いしない) | 未購入 |
| 通知待ち(決済済み、Webhook未処理) | false | 「反映中」。再購入させず、再確認を提供 | 有効(遅延が続けば問い合わせ導線) |
| 有効 | true | 解除表示 | 返金・取消 |
| 返金・取消 | false | 解除終了の説明。既存アイテムは消さず、新規追加だけ止める | 未購入 |
| 復元(再インストール・機種変更) | サーバーの値のまま | 同じアカウントでログインすれば反映済み | 有効。未反映の取引は再照会 |
| 購入者の脱退 | 変えない(グループの権利) | 残るメンバーに解除表示 | - |
| グループ削除 | 文書ごと消える | - | 別グループへの付け替えは対象外(問い合わせ対応。方針は要決定) |

## 必要な設計

1. 購入前に、サーバーで purchase intent(uid, groupId, 期限)を作る。所属を検証し、1ユーザーの有効なintentは1件にする。
2. RevenueCat Webhookを受けるHTTP Functionを置く。`app_user_id` だけではgroupIdが決まらないので、intentで取引をgroupに結び付ける。
3. 認証: ダッシュボードで設定する `Authorization` ヘッダを毎回検証し、可能ならHMAC署名(`X-RevenueCat-Webhook-Signature`、生の本文で検証)も使う。
4. 冪等: event `id` を記録して再送を無視し、さらに「1 transaction = 1 group」を固定する。
5. 反映前にRevenueCatのREST APIで取引を再照会する。返金は `CANCELLATION` イベントで届く想定(sandboxで実物を確認する)。
6. intentのない取引(旧アプリからの購入、期限切れ)は「未割当」として保存し、本人が自分の所属グループを1つ選ぶ処理を用意する。
7. intent・取引記録はサーバー専用コレクションにする(Rulesで許可を書かなければ拒否される)。

外部資料(2026-12-23に検索結果経由で確認。`www.revenuecat.com` は本文を直接取得できず、実装前に原文確認が必要):

- Webhookの認証・署名・再送: https://www.revenuecat.com/docs/integrations/webhooks
- イベント種別と項目(`id` による重複排除、返金): https://www.revenuecat.com/docs/integrations/webhooks/event-types-and-fields
- 消耗型は復元できないという回答(公式フォーラム): https://community.revenuecat.com/sdks-51/are-app-store-non-subs-purchases-intended-to-be-restorable-6173

ストア審査上の復元ボタンの要否も、商品種別の確定後に確認する(未確認)。

## 別Issue案

### A. 署名検証済みWebhookで購入を `group.premium` に反映する(sandboxで未反映を再現した場合に起票)

- 背景: クライアントは `premium` を更新できず、サーバー側の反映経路がリポジトリにない。
- 対応: 上の「必要な設計」1-7と、状態定義の画面表示(日英)。
- 完了条件: sandbox購入で対象groupだけが `true` になる / 再送しても結果が同じ / 非所属groupには適用できない / 返金で `false` / 再インストール後も解除状態 / 旧アプリの購入が未割当として残り回収できる。
- 対象外: 新しい料金プラン、価格変更。
- テスト: Webhookの認証失敗・重複・順序逆転・intentなし・返金のFunctionsテスト、intentと取引記録をクライアントが読み書きできないRulesテスト、sandbox実機確認。

### B. (security) グループ作成と件数上限の Rules の厳格化(別途対応)

- 対応: 詳細は対応時に記載する。開始前に、配布版の互換と、30件を超える既存グループの件数分布・扱いを確認して仕様を決める。
- 対象外: プランの変更。

## 完了条件の状況

| #130の完了条件 | 状況 |
|---|---|
| sandbox購入でサーバー経路により `true` になり上限解除 | 未達(未検証)。コード上は経路なし |
| 再インストール・機種変更後の復元 | 未達(未検証)。復元処理の呼び出しなし |
| 別groupへの適用・protected field更新・再送の防止 | 一部: クライアントからの `premium` 更新はRulesで拒否。残りは未対応 |
| キャンセル・保留・返金・通知遅延の状態定義 | 本書で案を定義 |
| 未反映を再現したら別Issueへ切り出し | 起票文案を用意。再現と起票は未実施 |
