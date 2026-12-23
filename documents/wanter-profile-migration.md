# 「ほしい人」の管理対象プロフィール移行設計

状態: 提案(実装未着手) / 対象Issue: #170 / 調査日: 2026-12-23 / 調査時commit: 9c5bcbe

## 背景と決定

ほしい人は自由入力の文字列で、表記揺れ・改名・同名を区別できない。グループ配下に `wanters` を追加し、itemに任意の `wanterId` を足す。**`wanterName` は残して正とし、`wanterId` は補助情報**とする。旧アプリが動き続けることを最優先にする。子どものログインは不要。

#152〜#154(ほしい人フィルタ)は `wanterName` の完全一致で先に実装してよく、本設計を待たない。

## 現状(コードで確認)

| 事実 | 根拠 |
|---|---|
| itemの `wanterName` は任意の自由文字列。最大30文字(クライアント側設定) | `packages/infrastructure/firebase/lib/src/item/model/firestore_item_model.dart:15`、`packages/application/lib/src/item/config/item_config.dart` |
| 候補は `wanterNames`。IDは NFKC・trim・空白圧縮・小文字化した名前のsha256 | `functions/src/name-suggestions.js:10-44` |
| 候補はitemの書き込みトリガーで追加され、名前を消しても残る | 同 `:50-60`、`functions/index.js:186-189`、`functions/src/item-write.js` |
| 候補はクライアントから書けない | `firestore.rules:143-146` |
| itemはメンバー全員が自由に書ける | `firestore.rules:131-133` |
| **itemの更新は文書全体の `set`**(モデルにないfieldは消える) | `packages/infrastructure/firebase/lib/src/item/repository/firebase_item_repository.dart:253-272` |
| 別グループへのコピー・移動は `wanterName` を引き継ぐ | `item_usecase.dart:285-298` |
| 分析画面のほしい人絞り込みは **purchases** の `wanterName` を完全一致検索する | `firebase_analyze_repository.dart:139-145` |
| 一方、purchaseのモデルに `wanterName` はなく、書き込むコードも見つからない | `firestore_purchase_model.dart:12-23`、`firebase_purchase_repository.dart:64-73`、functionsのgrep |

最後の2行から、分析のほしい人絞り込みは現状一致しない見込み(実機・本番データは未確認)。本移行とは別Issueにする。

## schema

`groups/{groupId}/wanters/{wanterId}`

| field | 内容 |
|---|---|
| `displayName` | 表示名(1〜30文字) |
| `normalizedName` | `normalizeSuggestionName` と同じ正規化 |
| `aliases` | 旧名の正規化値の配列(改名・統合で追加) |
| `linkedUid` | 任意。グループメンバーのuid |
| `archivedAt` | 任意。削除の代わり |
| `mergedInto` | 任意。統合先の `wanterId`(1段に保つ) |
| `createdAt` / `updatedAt` | サーバー時刻 |

`items` には任意の `wanterId` を追加する。新アプリは `wanterName` と `wanterId` を必ず同時に書く。コピー・移動では `wanterId` を引き継がず、移動先のトリガーで解決する。同名の別人があり得るため、`normalizedName` に一意制約は置かない。

## 旧アプリとの互換

旧アプリでitemを編集すると `wanterId` が消える。サーバーの `onWriteItem` で次の順に補う。

1. 変更前に `wanterId` があり、変更後にはなく、正規化した `wanterName` が同じ → 変更前の `wanterId` を戻す(同名の別人も保てる)。
2. それ以外で `wanterId` がない → 有効な(archive・統合されていない)wanterの `normalizedName` / `aliases` に**ちょうど1件**一致すれば付ける。0件・複数件は未割当のまま。
3. 旧アプリで名前を変えた場合は2で解決する。改名前の名前は `aliases` で解決する。

トリガーは現在のfield値と違うときだけ `wanterId` のみを部分更新し、自己ループを防ぐ。トリガーは順序保証がなく重複もあるため、transactionで現在の文書を読み、`wanterName` がイベント時と同じ場合だけ更新する。旧アプリは未知のfieldを読み飛ばせる見込み(配布版で未確認)。

## 名寄せ・同名・改名

- 自動統合は正規化後の完全一致だけ(backfill時に同じ正規化値は1件にする)。ひらがな/カタカナ違い、敬称違いは自動統合しない。
- 同名の別人は大人が「分割」して作り、itemを選んで付け替える。同名があると旧アプリの新規itemは未割当になる。
- 改名の案: (a) 表示は `wanterId` で解決し、itemは書き換えない / (b) サーバーで該当itemの `wanterName` も一括更新する。**(b)を採用**。旧アプリ、`wanterName` 絞り込み、検索が新しい名前になる。500件以下のbatchで再実行可能にし、旧名は `aliases` に残す。
- 旧アプリの候補(`wanterNames`)には旧名が残る。旧名で保存されてもaliasで解決する。

## 権限と削除

- 閲覧: グループメンバー。作成・改名・紐付け: 大人(`participants/{uid}.ageGroup == 'adult'`、`firestore.rules:29-34` の既存方式)。
- 統合・分割・削除: ownerに限定する案もあるが、**大人**とする。家庭内で複数の保護者が管理でき、archiveと `mergedInto` で戻せるため。
- `ageGroup` は本人の申告値(作成時に選び、以後クライアントから変更不可: `firestore.rules:72,78-80`)。
- Rulesで許可fieldと型を限定し、`delete` は禁止。統合・分割・改名の一括更新はcallableで行う。
- itemの `wanterId` はメンバーが書けるため、存在しないIDは未割当として扱う。
- 削除はarchive。itemの名前と履歴は残し、候補と自動割当からは外す。
- 退会者の `linkedUid` は外し、wanterは残す。

## 通知

`linkedUid` がある場合だけ、将来の「本人向け通知」の候補にできる。既定の通知対象・内容は変えない。子ども本人に紐づく通知は、surprise情報を含めない。

## UI

- 作成・編集: 既存の入力欄で候補を選ぶと `wanterId` が付く。新しい名前の自由入力も残す。
- 管理画面(大人のみ): 一覧、改名、メンバー紐付け、統合、分割、archive、未割当itemの一覧。
- 子ども: 選択と閲覧のみ。日英の文言を追加する。

## 段階移行とrollback

| 段階 | 内容 | 次へ進めない条件 | rollback |
|---|---|---|---|
| P0 | schema、Rules、index、callable、トリガー(割当は無効) | Rulesテスト失敗 | 追加分を戻す |
| P1 | dual-read対応アプリ(`wanterId` があれば利用、なければ名前)。item更新で `wanterId` を保持 | 旧版作成itemの表示に差異 | アプリは名前表示に戻せる |
| P2 | トリガー有効化とbackfill | dry-runと実行の件数不一致、書き込み失敗、未割当が想定超 | トリガー停止。`wanterId` は無視すればよい |
| P3 | 管理UIを公開 | 統合・分割の誤りが復旧できない | UIを隠す |
| P4 | `wanterName` 依存の縮小 | 旧版の利用が十分減るまで行わない | P3の状態を維持 |

backfillは `functions/src/firestore-migration.js` と `functions/scripts/migrate-firestore-data.js` の方式(dry-run既定、BulkWriter、再実行可能)に合わせる。照合項目は、名前ありitem数 = 割当済み + 未割当、グループごとの正規化名の数 = 作成wanter数。どの段階でも `wanterName` は消さないので、戻すときは `wanterId` を無視して `wanterName` を表示する。(b)の改名で書き換えた名前は自動では戻らないため、旧名(`aliases`)を使って再改名する。

## テスト観点と未確認

- 旧アプリ相当の全置換後に `wanterId` が復元される(同名2人を含む)/ 改名と旧アプリ編集の競合 / 子どもの管理操作拒否 / 別グループのwanter参照。
- 未確認: 本番のitem数・表記揺れの量、旧版の利用割合。
