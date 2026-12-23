# ADR 0002: 招待の参加前プレビューと確認画面

- 状態: 提案
- 対象Issue: #160（関連 #156 #158）
- 調査日: 2026-12-23 / 調査時commit: 9c5bcbe

## 背景

招待リンクの画面は開いた直後に参加する。確認画面を挟みたいが、未参加者にグループ情報を返すため公開範囲を決める必要がある。

## 決定

1. 新しい callable `v2PreviewInvite`（認証 + App Check 必須）が最小情報だけを返し、ユーザーの確認後に `v2JoinGroup` を呼ぶ。
2. `v2JoinGroup` の入出力は変えない（配布済みの旧アプリ用）。
3. 招待リンクとグループ作成の Rules を厳格化する（別途対応。本ADRとは独立に先行してよい）。

## 現状（コードで確認）

| 内容 | 根拠 |
|---|---|
| 描画直後に `joinGroup` を呼び、結果によらずグループ一覧へ移る | `apps/app/lib/app/pages/group/share_link_page.dart:15-21,29-54` |
| 認証、リンク存在、期限、参加済み、参加グループ上限を検証して join | `functions/src/join-group.js:49-116` |
| `v2JoinGroup` は App Check 必須 | `functions/index.js:109-114` |
| 有効期限は3日 | `packages/application/lib/src/group/config/group_config.dart:7` |
| ID は Firestore の自動ID。リンクは Branch の短縮URL | `packages/infrastructure/firebase/lib/src/group/repository/firebase_group_repository.dart:165-183`、`group_usecase.dart:199-217` |
| ID入りの URI が logger、path が Analytics に渡る | `current_route_provider.dart:40,43`、`routes_data.dart:129`。短縮URLも `branch_deep_link_service.dart:34` で出力 |

## プレビューAPI

入力: `{shareLinkId}`。出力:

| 項目 | 返す条件 |
|---|---|
| `status`: `available` / `expired` / `already_joined` / `over_limit` / `invalid` | 常に |
| `groupName`、`memberCount`、`expiresAt` | `available` / `already_joined` / `over_limit` のみ |

- 返さない: groupId、メンバー名、uid、owner、年齢区分、アイテム、画像。
- グループ名と人数は**リンクを持つ人（ログイン済み）には見える**。これは受け入れる。
- `invalid` はリンクがない場合とグループが削除済みの場合を区別しない。
- 認証がなければ、または `users` 文書がなければ、`status` ではなく `v2JoinGroup` と同じ `{errorCode}` 形式（`not-auth`）を返し、グループ情報は返さない。
- 判定順と上限値（Remote Config）は `join-group.js` と関数を共有する。

## 秘密URLと画面

- リンクは「持っていれば参加できる」秘密として扱う。ID を Functions のログに出さない。クライアントの logger / Analytics は route テンプレート化する（#163/#164）。Branch 側に URL が保存される前提で、期限を短く保つ。
- 未ログイン時はグループ名を出さず「招待を確認するにはログイン」と表示する。ログイン後も同じ招待に戻る仕組みは #156（現状の redirect はリンクを保持しない: `router_notifier_provider.dart:44-49`）。
- 確認画面はグループ名・人数・期限と「参加」「やめる」を表示する。「やめる」は何も書き込まない。
- preview の結果は信用せず、join で再検証する。ボタンは処理中は無効にする。二重送信で返る `joined-group` を成功相当に扱うかは #158 で決める。
- `expired` / `invalid` / `over_limit` の文言と次の操作は #158。

## 濫用対策

- App Check 必須 + 認証必須。
- uid 単位のレート制限（仮の値: 10回/分）。Admin SDK だけが書く Firestore カウンタで実装する（Rules は既定拒否）。匿名アカウントの作り直しは防げないため、レート制限だけを防御にしない（Rules の厳格化は別途対応）。
- 失敗理由は上の status だけにする。
- リンクの失効（取り消し）操作は現状ない。別Issue。

## Rules の厳格化（別途対応）

招待リンクとグループ作成の Rules を厳格化する。詳細は対応時に記載する。配布済みの旧アプリへの影響を確認し、Rules テストを付ける。

## 影響・互換性

- `v2PreviewInvite` は追加だけ。旧アプリは従来どおり即時参加する（確認画面は新版から）。
- Functions を先にデプロイしてからクライアントを配布する。

## 対象外

メンバー名・アイコンの表示、招待の承認制、人数上限の変更。

## 未確認事項

本番の Rules がリポジトリと同じか、Firestore の App Check enforcement の有無（コンソール）、旧版の利用状況、レート制限の適正値。

## 後続Issue案

1. **[security] 招待リンクとグループ作成の Rules を厳格化**: 優先度高。
2. `v2PreviewInvite` callable（status、最小項目、レート制限、unit test）。
3. 招待の確認UI（#156 の後。#158 と文言を合わせる）。
4. 招待の失効操作と期限の検証。
