# ADR 0001: 外部共有の受信方式

- 状態: 提案
- 対象Issue: #141（後続 #142 #143 #144 #145 #151）
- 調査日: 2026-12-23 / 調査時commit: 9c5bcbe

## 背景

他アプリから共有したURLで欲しい物を作り始めたい。必要なのは Android `ACTION_SEND`、iOS Share Extension、Flutterへの受け渡し、cold/warm start、重複排除、認証前の保持。

## 決定

**外部pluginを追加せず、自前の薄い native channel を作り、domain の interface で包む。**

1. #142 は受信ID、重複排除、引き渡し成功後だけの消費、プロセス中断からの復元を求める。`receive_sharing_intent` 1.9.0 は受信IDもID指定の ack も持たない（下表）。iOSは App Group の単一キー `ShareKey` に上書きする（`ios/.../RSIShareViewController.swift:305-308`、`ReceiveSharingIntentPlugin.swift:6`）ため、消費分だけを安全に消せない。
2. 同 plugin の Android 実装は `ACTION_VIEW` も共有として流す（`android/.../ReceiveSharingIntentPlugin.kt:86-108`）。本アプリは Branch リンクを `VIEW` で受ける（`apps/app/android/app/src/main/AndroidManifest.xml:58-76`）ため混ざる。
3. 同 1.9.0 は iOS で SceneDelegate の採用が必須（`CHANGELOG.md` 1.9.0）。本アプリは未対応（`apps/app/ios/Runner/AppDelegate.swift:4-12`、`Info.plist` に scene 設定なし）で、Branch・FCM の起動経路まで影響する。
4. 今必要なのは URL 1件だけ。画像は #151 で channel に種別を足す。

短所: 両OSの native コードを自分で保守し、OS更新への追従とテストも自前になる。

## 現状（コードで確認）

| 項目 | 内容 | 根拠 |
|---|---|---|
| Activity | `singleTask`。`ACTION_SEND` の filter なし | `AndroidManifest.xml:34-83` |
| MainActivity | 使うのは `com.yakuran.family_wish_list`。`example/flutter_app/` にも別package の同名ファイルがある | `apps/app/android/app/src/main/kotlin/com/example/flutterfire_template/MainActivity.kt:1,5`、`build.gradle.kts:68` |
| Android | minSdk 35 / targetSdk 36 | `apps/app/android/app/build.gradle.kts:91-92` |
| iOS | deployment 15.0、SPM有効、App Group の entitlement なし | `project.pbxproj:663`、`apps/app/pubspec.yaml:96`、`Runner.entitlements`、`RunnerRelease.entitlements` |
| Branch | `+clicked_branch_link` の時だけ遷移 | `packages/infrastructure/branch/lib/src/core/service/branch_deep_link_service.dart:45-56`、`apps/app/lib/app/routes/src/dynamic_link_listener.dart:17-30` |
| 認証・登録 | 未認証・未登録は redirect | `apps/app/lib/app/routes/src/providers/router_notifier_provider.dart:30-60` |
| 作成フォーム | 初期値は `Item` からのみ。URL初期値の入口はない | `apps/app/lib/app/pages/item/controllers/item_edit_form_controller.dart:12-31` |

## 比較

保守状況は pub.dev API（`https://pub.dev/api/packages/<name>` と `/score`、2026-12-23取得）。GitHub の archive 状態・Issue・最終pushは未確認。

| 方式 | 最新版（公開日）/ 30日DL | OS制約 | 本件への適合 |
|---|---|---|---|
| receive_sharing_intent | 1.9.0（2026-06-24、前版 2024-10-21）/ 176,877 | Flutter 3.38+、iOS 13+、SPMのみ、SceneDelegate必須 | ID/ackなし。`VIEW` が混ざる |
| flutter_sharing_intent | 3.1.1（2026-12-14、3.0.0は前日）/ 15,906 | Flutter 3.41+、iOS 13+ | 下記。採用しない |
| share_handler | 0.0.25（2025-07-29）/ 117,308。native部の android 0.0.11（2025-07-29）、ios 0.0.15（2024-11-05） | 本体の宣言は Flutter 2.0+。iOSは旧native build（pub.devのtag） | native部のコードは未確認 |
| listen_sharing_intent | 1.9.2（2025-05-20）/ 10,259 | Flutter 3.24+ | 公開情報のみの比較。コード未確認 |
| 自前 channel | - | 現行の minSdk/iOS 15 のまま | 契約どおりに作れる |

`flutter_sharing_intent` 3.1.1（ソースで確認）は `isViewAction` で `VIEW` を区別でき、履歴起動の除外や保存状態による再配信防止もある（`FlutterSharingIntentPlugin.kt:205-231`）。ただし重複判定は内容の hash と 500ms で受信IDではなく（同 `:256-269`）、iOSは本体を開く設定では前の共有を上書きする（`FSIShareViewController.swift:579-589`）。`onListen` の受信データを `Log.d` に出す（`:393`）ため「URLをログに出さない」に反する。更新直後でAPIの安定性も未確認。

| 軸 | 自前 channel | 既存 plugin |
|---|---|---|
| cold / warm | pull に統一できる | initial と stream の2経路 |
| 重複・復元 | 受信IDと ack を設計できる | Dart側で内容から推測する |
| Branch 衝突 | `SEND` だけを扱う | plugin の実装次第 |
| 実装量・保守 | 大。自分で保守 | 小。更新と変更点に追従 |

## 詳細設計

### 契約

| 項目 | 内容 |
|---|---|
| 型 | 下記「型と channel」 |
| id | native が受信1回ごとに採番する UUID |
| URL抽出 | 下記「URL抽出の規則」。抽出は Dart の1か所だけ（native はテキストを渡す。iOSは URL attachment を優先） |
| 受け渡し | native が保留 → Dart が `getPending` で pull → 永続ストアに保存（#142）→ `ack(id)` |
| 通知 | 新着は引数なしの合図だけ。cold / warm / background復帰は同じ pull 経路 |
| 保持 | 未処理は最新1件、下書きは1件。期限は受信から24時間（下記「状態と遷移」） |
| 消費 | 作成フォームへの引き渡し成功で受信は消費済み。以後は作成フォームの下書きとして、保存・破棄・期限切れまで保持 |
| キャンセル | 下書きを保持するか破棄するかをユーザーが選ぶ（#143） |
| 重複 | 同じ id は1回だけ処理。同じURLを別の操作で共有したら別の受信 |
| 保存 | 自動保存しない。既存の ItemCreate フォーム（URL初期値の入口は #146）で確認する |
| 遷移 | 遷移先は固定の内部route。URLは route のパスや query に入れず、state で渡す |
| ログ | URL、共有テキスト、商品名を logger・Analytics・Crashlytics・例外文字列に出さない |

#### 型と channel（#142 / #144 / #145 / #151 共通）

| 型 | 項目 | 用途 |
|---|---|---|
| `RawIncomingShare` | `v`（int、現在1）、`kind`（`text` / `image`）、`id`、`receivedAt`（epoch ミリ秒）、`source`（`android_send` / `ios_share_extension`）、`text`。`image` は `text` が任意で、`imagePath`（保留内のファイル）か `imageError`（`too_large` / `unreadable`）を持つ | native から Dart へ渡す生データ |
| `IncomingShare` | `id`、`receivedAt`、`source`、`url`（任意）、`image`（任意。ファイル名と形式）。どちらかは必ず持つ | Dart が抽出・取り込みした後の domain の型（#142 / #151） |

- MethodChannel 名は `korehosi/incoming_share`（flavor 共通）。
- Dart → native: `getPending()` は `RawIncomingShare` の各項目を持つ Map の List（`receivedAt` の昇順、なければ空）。`ack({"id": ...})` はその1件を削除（存在しない id も成功）。`clear()` は全件削除。
- native → Dart: `onIncomingShare`（引数なし）。
- Dart は未知の `v` / `kind` の受信を処理せず `ack` する。
- `launch`（analytics 用）は Dart が決める。プロセス起動後の最初の `getPending` で得た受信が `cold`、それ以降（新着の合図、background復帰）は `warm`。

#### native 側の保留

| 項目 | 内容 |
|---|---|
| 保存先 | Android: アプリ専用の SharedPreferences `incoming_share`。iOS: App Group コンテナの `IncomingShare/<id>.json`（atomic に書く） |
| 件数 | 最大10件。超えたら古い順に削除 |
| 期限 | 24時間を超えたものは、書き込み時と `getPending` 時に削除して返さない |
| テキスト長 | 8,193 UTF-16コードユニットを超える分は保存しない（サロゲートペアは割らず、超過を Dart が判別できる長さを残す） |
| ログアウト | Dart が `clear()` を呼ぶ |

残余: 本体を開かず次の共有もない場合、期限を過ぎた entry は次の起動まで端末に残る（読まれず削除される）。

#### ack と重複排除

- Dart は `getPending` の全件を判定し、有効な最新1件を pending に保存してから、全件を `ack` する。URLなし・不正・期限切れ・置き換えられた古い受信も `ack` する（案内が繰り返し出ないようにする）。
- 判定した id は、`receivedAt` から24時間「処理済み id」として永続ストアに残す。保存後・`ack` 前に落ちて同じ id を再取得した場合は、何もせず `ack` だけする。
- ログアウトでは pending、下書き、処理済み id、native の保留を削除する。

#### URL抽出の規則

入力の先頭8,192 UTF-16コードユニットを走査する。候補は `http://` / `https://`（大文字小文字を区別しない）で始まり、空白（全角を含む）・改行・`<` `>` `"` の手前まで。最初の有効な候補を採る。候補の末尾にある句読点（`。` `、` `．` `，` `.` `,` `!` `?` `！` `？` `;` `:` `；` `：`）と、候補内に対応する開き括弧がない閉じ括弧（`)` `）` `」` `』` `]` `】` `>`）は、文章の一部として除いてから判定する。対応の取れた括弧（`…/Foo_(bar)` など）は残す。有効とは、host があり、userinfo がなく、2,048文字以下のもの。

| 入力 | 判定 | ユーザーへの表示 |
|---|---|---|
| 有効な候補がある | `accepted`（最初の有効な1件） | 作成フォームへ |
| 走査範囲に候補がない（空、他の scheme を含む） | `no_url` | 「URLがありません」 |
| 元の入力が8,192を超え、候補が切れ目まで続く | その候補は数えない（他になければ `no_url`） | 同上 |
| 候補はあるがすべて無効（host無し、userinfo付き、2,048超） | `invalid` | 同上 |

#### 状態と遷移

受信は `pending`（未消費）、引き渡し後は `draft`（作成フォームの下書き）。永続化する下書きは `id`、`receivedAt`、`source`、`url` で、フォームの他の入力値は復元しない。引き渡し成功とは、URLを設定した作成フォームが表示され、`pending` から `draft` への置き換えを1回の書き込みで保存できた状態（#142 の「引き渡し成功後にのみ消費」に対応）。

| 出来事 | `pending` | `draft`（フォーム表示中） | `draft`（保持中、フォームは閉） |
|---|---|---|---|
| 作成フォームを表示 | `draft` へ（受信は消費済み） | - | 再開すると表示中へ |
| 保存成功 | - | 削除 | - |
| 保存失敗 | - | 保持（フォームに残る） | - |
| キャンセル（保持を選択） | - | 保持中へ | - |
| キャンセル（破棄を選択） | - | 削除 | - |
| プロセス終了 | 残る（次回起動で再開） | 保持中として残る | 残る |
| 新着（有効なURL） | 新しい受信で置換 | 下書きは置換せず、新着を `pending` で待たせる（最新1件） | 新着を `pending` にし、引き渡し時に古い下書きを置換 |
| 受信から24時間超過 | 削除 | 端末の保存は削除。開いているフォームは閉じず保存できる | 削除 |
| ログアウト | 削除 | 削除 | 削除 |

保持中の下書きは、次の起動・前面復帰で再開か破棄かを尋ねる（UIは #143）。フォームを閉じた時点で待っている `pending` があれば、それを次に引き渡す。

`ItemCreate` を開くと入力URLのサイトへサムネイル取得が走る（`item_edit_url_date_section.dart:62-79`）。共有URLの外部アクセス・サーバー送信は、ログインしてフォームが開いた後に限る。初期値は dirty 扱いにならないので、戻る操作の確認（`item_edit_page.dart:77-81`）は #143 で調整する。`current_route_provider.dart:40,43` は URI全体を logger に、path を screenName に渡すため、上の「遷移」の規則が必要。

### 認証前とルーティング

受信は認証状態に依存しない。ストアに保持し、認証・ユーザー登録・グループ選択（複数候補のとき）の完了後にフォームを開く。通常起動と通知 deep link の挙動は変えない。

残余: アプリの停止中に認証が失われ、直前の利用者を観測できないまま別の利用者がログインした場合は、保持分が期限（受信から24時間以内）まで残る。

### Android（#144）

- `ACTION_SEND` + `text/plain` のみ。`SEND_MULTIPLE` と image は対象外。
- `onCreate` と `onNewIntent` の両方で受ける。`onNewIntent` は `super` を呼び、Branch などの処理を残す。
- 同じ Intent の再処理（Activity 再生成、最近使ったアプリからの再起動）を防ぐため、処理した Intent に extra を付け、保存状態がある `onCreate` では Intent を処理せず、`FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY` が付いた Intent は共有として処理しない。

### iOS（#145）

- Extension は App Group に最小payload（id、受信時刻、テキスト/URL）を書くだけ。通信・保存・Firebase初期化はしない。受信ごとに別エントリで書き、上書きしない。
- Extension から本体を開く公式手段は前提にしない。Apple の App Extension Programming Guide（<https://developer.apple.com/library/archive/documentation/General/Conceptual/ExtensibilityPG/ExtensionOverview.html>、2026-12-23取得、アーカイブ文書）は `NSExtensionContext` の `openURL` で本体を開けるのは Today widget だけとする。responder chain の `openURL:` には頼らず、「アプリを開いて続ける」と表示し、本体の foreground 復帰で pull する。
- App Group ID は dev / prod で分ける。entitlements は flavor 共通のため build 設定の変数で切り替える。Extension の bundle ID、provisioning、Privacy Manifest は #145 で決めて手順に記録する。

### 画像（#151）

- 対象は1枚。画像とURLが両方あれば両方使い、画像があればURLがなくても受け入れる。
- native は画像を保留領域のファイルにコピーする。10MiB以上は保存せず `imageError` を渡す。Android は `content://` だけを受け（`file://` と自アプリの provider は拒否）、コピーは別スレッドで行い、終えてから保留に登録して合図を送る(30秒で終わらなければ読めなかった扱い)。`getPending` はコピー中の画像を含めない。iOS は復号せずにコピーする。
- Dart は Application Support の `incoming_shares/<id>` へ取り込む。保存するのはファイル名だけ。順序は「取り込み → 検証 → 状態を保存 → `ack`」で、`ack` 前に落ちても取得し直せる。
- 検証: 10MiB未満、先頭バイトで jpeg / png / webp / gif / heic を判定（宣言されたMIMEは使わない）、復号できること。heic は JPEG へ変換する。不合格は理由を案内し、URLがあればURLだけを使う。
- `ack`・`clear`・期限・10件の上限で native のファイルも消す。取り込んだファイルは、保存・破棄・置換・期限切れ・ログアウトと起動時（状態にない id）に消す。表示中のフォームの分は閉じるまで残す。
- 状態の保存形式は版2。版1（URLだけ）も読む。
- 共有を受けただけでは Storage へ送らない。

## 影響・互換性

- サーバー、Firestore Rules、既存の配布版に影響しない。
- iOSは Extension target と App Group の追加でアプリの署名設定が変わる。
- 参考（本ADRの対象外、要確認）: `RunnerRelease.entitlements` の associated-domains には `applinks:` 接頭辞がない（Release 構成が使う。`project.pbxproj:954`）。リリース版の Universal Links に影響する可能性がある。

## 未確認事項

- 実機・共有シートでの挙動（アプリ名/アイコン表示を含む）、iOS の Extension 終了後の操作性。
- Branch SDK が `SEND` Intent に反応しないこと（#144 で確認）。
- 各 plugin の GitHub 上の保守状況、share_handler / listen_sharing_intent の native 実装。

## 見直し条件

UIScene への移行が済み、plugin が受信IDと ack を備えた場合。または #151 の画像処理が大きくなった場合。

## 後続Issue

#142（型・ストア・抽出規則・unit test）→ #144（Android）/ #145（iOS）→ #143（認証・グループ選択後の再開）→ #146（URL初期値の入口とプリフィル、保存・キャンセル後の状態更新）→ #150（受け入れテスト）→ #151（画像）。

## #141 完了条件との対応

| 完了条件 | 対応 |
|---|---|
| 1回につき最初の有効な `http/https` URL 1件 | 契約「URL抽出」 |
| 自動保存せず既存の作成フォームで確認 | 契約「保存」 |
| URLや商品名をログ・Analyticsへ出さない | 契約「ログ」「遷移」 |
| 保守状況・最終更新・OS制約の記録 | 「比較」。GitHub側は未確認 |
