# ダッシュボードとbaseline

状態: 定義のみ(イベントは一部実装で未公開・DebugView未確認、管理画面の操作は未実施)
対象Issue: #165
調査日: 2026-12-23
調査時commit: 9c5bcbe

イベント名とparameterは `documents/analytics-events.md`(#163)に従う。

GA4の操作は公式ヘルプの本文を取得できず、検索結果の抜粋で確認した(2026-12-23)。画面の名称は作業時に本文で確認する。

- [Funnel exploration](https://support.google.com/analytics/answer/9327974)
- [Event-scoped custom dimensions](https://support.google.com/analytics/answer/14239696)
- [Data retention](https://support.google.com/analytics/answer/7667196)
- [Configuration limits](https://support.google.com/analytics/answer/12229528)

## 前提

1. #164 が実装され、その版が公開されていること。
2. 本番のイベントがDebugViewまたはリアルタイムで確認できること。禁止値(ID、URL、商品名など)が無いことも確認する。
3. データ保持を確認する。探索は保持期間を超える生データを参照できない。抜粋では標準プロパティの既定は2か月で、14か月を選べる。変更する値は #161 の人の確認事項(`documents/privacy-inventory.md`)。
4. #164の公開前のデータは使わない。

## ファネル定義

各ステップは表の順(直接または間接)で成立したユーザーを数える。platformで内訳を出す。

| ID | ステップ | 見るもの |
|---|---|---|
| F-1 共有から作成 | `incoming_share_received`(`result=accepted`) → `share_draft_shown` → `item_create_completed`(`input_source=share`, `result=success`) | 受信から作成までの脱落。`launch`、`auth_path` 別 |
| F-2 詳細から予約 | `item_detail_viewed` → `purchase_reserve_result` | `result` が `success` / `conflict` / `failed` の内訳。`entry` 別 |
| F-3 招待から参加 | `invite_opened` → `invite_join_result`。#160の確認画面の導入後は `invite_opened` → `invite_preview_result`(`result=available`) → `invite_join_result` | プレビューと参加の `result` 別内訳、`success` の割合 |
| F-4 絞り込み利用 | `wanter_filter_applied`(`action=apply`) | 利用ユーザー数と回数、`clear` との比(ファネルではなく利用状況) |

- 種類: 基本はclosedファネル(最初のステップから入った人だけ)。F-2の `entry=list` は詳細を経ないため、openファネル(途中から参加可)でも見る。
- 期間窓: 各ステップ間は同じ日を目安に30分〜24時間で設定し、選んだ値を記録欄に書く。共有は認証を挟むため24時間を既定にする。
- 限界: ユーザーIDを送らないので、同一ユーザーはアプリのインスタンス単位でしか追えない。端末変更や再インストール、Web版とアプリ版は別ユーザーになる。件数の割合を個人の成功率とは読まない。
- F-2は `item_detail_viewed` と予約が同じ商品かを区別できない(IDを送らないため)。

## custom dimension の登録

管理 > データの表示 > カスタム定義 > カスタムディメンションを作成(編集者以上の権限)。スコープは「イベント」。

| dimension名(例) | イベントparameter |
|---|---|
| 入力経路 | `input_source` |
| 結果 | `result` |
| 起動種別 | `launch` |
| 認証経路 | `auth_path` |
| 予約入口 | `entry` |
| 絞り込み操作 | `action` |
| 取得時間区分 | `duration_bucket` |
| プラットフォーム(アプリ定義) | `platform` |

標準プロパティのイベントスコープは50個まで(抜粋)。登録前に収集されていることを確認する。反映まで24〜48時間かかる。`result` はイベントごとに値が違うため、必ずイベント名で絞って使う。

## 作成手順

1. 上のdimensionを登録する。
2. 探索で「ファネルデータ探索」を作り、F-1〜F-3のステップ条件(イベント名とdimensionの値)を設定する。内訳は `platform`。
3. F-4は自由形式の探索で、イベント名 × `action` × `platform` のイベント数とユーザー数を出す。
4. 探索の名前を `F-1` のように揃え、閲覧者を共有する(共有先の設定は各自の管理画面で確認)。
5. 定義を変えたら本書を更新し、変更前後の値を混ぜない。

## 品質基準

次の2件だけを、テスト結果で判定する。Analyticsでは判定しない。

| 基準 | 判定元 |
|---|---|
| 既知の予約上書き 0 件 | 予約の競合テスト(#134の受け入れテスト)の結果 |
| テストマトリクスでの共有・招待の取りこぼし 0 件 | cold/warm、認証前後などの共有・招待テストマトリクスの結果 |

`conflict` や `failed` の件数は傾向の参考にする。取りこぼしは、そもそもイベントが送られないため件数から0を示せない。

## baseline

数値目標は置かない。#164を含む版の公開日から2週間を記録してから、目標を別途決める。

## 記録欄

| 項目 | 値 |
|---|---|
| 公開版 / 公開日 | |
| 計測期間 | |
| データ保持設定 | |
| ファネル期間窓 | |

| 指標 | ios | android | web |
|---|---|---|---|
| F-1 accepted件数 | | | |
| F-1 draft表示率 | | | |
| F-1 作成成功率 | | | |
| F-2 予約 success / conflict / failed | | | |
| F-3 success率(内訳) | | | |
| F-4 利用ユーザー数 | | | |

未完了: #164の実装と公開、dimension登録、探索の作成、baselineの記録。
