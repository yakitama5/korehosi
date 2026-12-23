# 改善指標のイベント契約

状態: 一部実装(共有受信・下書き・取得結果の送信は未実装、下の「実装状況」)
対象Issue: #163(実装 #164、集計 #165)
調査日: 2026-12-23
調査時commit: 9c5bcbe

## 実装状況

- 型は `packages/domain/lib/src/common/value_object/analytics_event.dart`、送信は `packages/infrastructure/firebase/lib/src/user/service/firebase_analytics_service.dart`。
- `incoming_share_received`、`share_draft_shown`、`metadata_fetch_result` は型と契約テストだけで、呼び出し元は無い(外部共有 #142〜と取得のusecase化 #147〜の後に追加する)。`item_create_completed` の `input_source=share` も同じ。
- `invite_preview_result` は #160 の画面が無いため型も作っていない。
- 収集を止める設定と同意UIは無い。詳細は `documents/privacy-inventory.md` の「収集設定」。

## 共通ルール

- 共通parameterは `platform`(`ios` / `android` / `web`)。GA4の自動収集の「プラットフォーム」でも分けられるが、集計条件を固定するため明示する。
- 入力経路のparameter名は `input_source` にする。`source` はGA4の流入元を表す名前と紛らわしいため使わない。
- 値は固定の列挙値(小文字snake_case)だけ。APIは sealed class / enum で表し、`String` や `Map` を受け取らない。
- 名前は40文字以内、英字始まりの英数字と `_`、parameterは1イベント25個まで([GA4の収集上限](https://support.google.com/analytics/answer/9267744)、本文は取得できず検索結果の抜粋で確認、2026-12-23)。
- 送信は状態遷移が成立した usecase で1回だけ行う。UIの再描画や監視の再購読では送らない。
- 送信の失敗は握りつぶし、本処理を失敗させない。

## イベント

担当層は送信を呼ぶ場所。型定義は domain、送信実装は infrastructure。

| event | parameter(`platform` 以外) | 発火条件(1回) | 発火しない場合 | 担当層 |
|---|---|---|---|---|
| `incoming_share_received` | `input_source`: `android_send` / `ios_share_extension`、`result`: `accepted` / `no_url` / `invalid`、`launch`: `cold` / `warm` | Dartが受信1件を取得して判定した時(受信IDごと) | 再取得・復元した同じ受信ID、判定前に期限切れだった受信 | application(受信usecase) |
| `share_draft_shown` | `input_source`(同上)、`auth_path`: `direct` / `after_auth` / `after_group_select` | 共有URL入りの作成フォームを初めて表示した時 | 画面の再build、同じ受信IDの再表示、破棄・期限切れ | application。表示の通知はpresentation |
| `metadata_fetch_result` | `result`: `success` / `partial` / `timeout` / `failed`、`duration_bucket`: `lt_1s` / `1_3s` / `3_10s` / `gte_10s` | 1つのURLの取得が終わった時 | URL形式不正、取得済みURL、入力変更で結果を捨てた時 | application(取得をusecase化する) |
| `item_create_completed` | `input_source`: `manual` / `share`、`result`: `success` / `failed` / `limit` | 作成操作の完了時 | 更新・コピー、入力検証エラー、確認ダイアログでの取消 | application(`ItemUsecase.add`) |
| `purchase_reserve_result` | `entry`: `list` / `detail`、`result`: `success` / `conflict` / `failed` | 予約(購入情報の新規登録)の完了時 | 購入情報の更新・削除、入力検証エラー | application(`PurchaseUsecase.add`) |
| `wanter_filter_applied` | `action`: `apply` / `clear` | ほしい人の絞り込みを適用・解除し、値が変わった時 | 同じ値の再選択、ダイアログ取消、画面の再表示 | application(絞り込み状態の変更) |
| `invite_join_result` | `result`: `success` / `already_joined` / `expired` / `over_limit` / `invalid` / `not_auth` / `failed` | 参加要求1回の結果が確定した時 | 画面の再build。参加を要求していない時 | application(`GroupUsecase.joinGroup`) |

### #165 のファネル用の追加提案

次の3つは #163 の候補一覧に無い追加。parameterは表に書いたものと `platform`。

| event | 発火条件 | 発火しない場合 | 担当層 |
|---|---|---|---|
| `invite_opened`(追加) | 招待リンクから招待画面を開いた時(1回の起動・タップにつき1回) | 画面の再build、認証後の同じリンクの再開 | presentation→application |
| `invite_preview_result`(追加、#160の確認画面の導入時) | 参加前プレビュー1回の結果が確定した時。`result`: `available` / `expired` / `already_joined` / `over_limit` / `invalid` / `not_auth` / `failed` | 画面の再build | application |
| `item_detail_viewed`(追加) | 欲しい物の詳細を開いた時 | 同じ画面の再build、データ再取得 | presentation→application |

### 補足

- `no_url` と `invalid` の境界、`launch`(`cold` はプロセス起動後の最初の取得、background復帰を含むそれ以外は `warm`)は `documents/adr/0001-external-share-receiving.md` の「URL抽出の規則」と「型と channel」に従う。
- #160の確認画面を入れると、期限切れ・無効・上限超過の人は参加を要求しない。その内訳は `invite_preview_result` で数える。
- `invite_join_result` の対応: 成功→`success`、`joinedGroup`→`already_joined`、`invalidDate`→`expired`、`overCount`→`over_limit`、`invalidRequest`→`invalid`、`notAuth`→`not_auth`、例外→`failed`。
- `purchase_reserve_result` の `conflict` は、現行の登録が `set` で上書きするため判定できない(`packages/infrastructure/firebase/lib/src/item/repository/firebase_purchase_repository.dart:83-91`)。競合検出(#134)の実装後に送る。
- 現行の招待画面は描画直後に参加する(`apps/app/lib/app/pages/group/share_link_page.dart:14-21`)。確認画面を入れる場合(#160)も、`invite_opened` は画面を開いた時、`invite_join_result` は参加要求の結果とする。
- `metadata_fetch_result` の `partial` は、取得に成功して商品名か画像の片方だけが得られた場合。打ち切りは10秒(`urlMetadataTimeout`)で、`timeout` は打ち切りに達した場合。`offline` と `unsupported` は `failed` に含める。

### 実装で決めたこと

- `auth_path` の優先順は `after_auth` > `after_group_select` > `direct`。プロセス終了後に再開した場合は `direct`。
- `purchase_reserve_result` の `entry`: 一覧のシートは `list`、詳細のシートと `PurchasePage` は `detail`(一覧のシートから「詳しく入力」で進んだ場合も `detail`)。
- `metadata_fetch_result` の `partial` は、タイトルか画像の片方だけを取得できた場合。どちらも無い取得成功、offline、非対応は `failed`。
- `duration_bucket`: 1秒未満 / 1秒以上3秒未満 / 3秒以上10秒未満 / 10秒以上。
- `wanter_filter_applied` は利用者の操作だけを数える。グループ切替による自動解除は送らない。一括解除は、ほしい人の条件があった場合だけ `clear`。
- `invite_opened` は、招待を保持した時(認証・登録の前を含む)か、招待画面が処理を始めた時のどちらかで1回送る。保持中に同じリンクを開き直した分と、再試行ボタンは数えない。
- `item_detail_viewed` は商品を最初に表示できた時に1回。削除済み・エラー・詳細内の横スワイプは数えない。ただし、横スワイプした先で予約すると表示中のrouteがその商品に変わるため、1件増える。

## 禁止する値

次はイベント名・parameter・user property・画面名に入れない。

URL、ドメイン、商品名、ほしい人、購入者名、メモ等の自由記述、uid / group / item / shareLink / 受信ID、年齢・ageGroup、価格、例外の文字列。

`setUserId` と user property は使わない(現行コードに呼び出しは無い)。受信IDは端末内の重複防止だけに使う。

## screen_view

screenNameはgo_routerのルートテンプレート(例 `/items/item/:itemId`)。一覧は `AnalyticsScreen.templates` で、一致しないものは `unknown` を送り、実パスは送らない。routeを増やすときは一覧にも追加する(テストで一致を確認している)。

Webは、初期化時の `send_page_view: false` と `page_location` をoriginだけにし、各イベントの `page_location` を「origin + テンプレート」にする。**GA4の拡張計測の「ブラウザの履歴イベントに基づくページの変更」はコードから止められない。管理画面で無効にし、実際の通信を確認するまで未完了**とする。

過去に収集した実IDの削除・保持の扱いは未確認(GA4の管理画面で判断する)。

## 重複・再試行

- 再試行はユーザーの新しい操作なら別に数える(例: 作成失敗後にもう一度保存)。
- 同じ受信IDは、アプリ再起動をまたいでも `incoming_share_received` と `share_draft_shown` を各1回にする。送信済みの印を受信データと一緒に保存する。
- 受信は作成フォームへの引き渡しで消費済みになる(ADR 0001)。`share_draft_shown` はその時に送る。`item_create_completed(input_source=share, result=success)` は下書きを削除するので再送しない。

## 同意と環境

決定: URL・自由記述・IDを送らない、本書の契約内イベントだけを送る。収集のOS/地域別の同意の要否は #161 の人の確認事項とし、SDKの既定の収集設定は変えない。

- 本書のイベント(とscreen_view、login、sign_up)は、debugビルドとemulator利用時は送信実装で送らない。DebugViewで確認するときだけ `--dart-define=analyticsDebug=true` で有効化する。
- Debugログに出してよいのはイベント名と固定の列挙値だけ。
- 現状の収集内容は `documents/privacy-inventory.md`(#161)の「収集設定」。

## テスト観点(#164)

- 各イベントが成立1回につき1回だけ送られる(再build、復元、再試行を含む)。
- 型で自由文字列を渡せない。fakeの記録に禁止値が含まれない。
- screen_viewが全ルートでテンプレートになり、ID入りのパスが送られない。
- Analyticsが例外を投げても、作成・予約・参加が成功する。
- iOS / Android / Webの `platform` が正しい。
