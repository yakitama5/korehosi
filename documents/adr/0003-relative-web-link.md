# ADR 0003: アプリ未導入の親族向け Web リンク（脅威モデル）

- 状態: 提案（実装未承認）
- 対象Issue: #169（関連 #134 #160）
- 調査日: 2026-12-23 / 調査時commit: 9c5bcbe

## 背景

祖父母などアプリ未導入の親族に欲しい物を見せ、贈り物の重複を避けたい。子どもの情報が URL の漏えいで外に出る危険がある。

## 決定

- **MVPは閲覧のみ。予約は第2段階**で、本ADRの着手条件を満たしてから判断する。
- 招待リンク（`shareLinks`）は流用しない。招待はグループ参加権を与える（`functions/src/join-group.js:110-116`）。
- Web閲覧者に Firestore を直接開かない。HTTP Function が許可した項目だけを返す。

## 現状（コードで確認）

| 内容 | 根拠 |
|---|---|
| Hosting は `apps/app/web` を公開し、全pathを `index.html` に rewrite。`X-Robots-Tag` などのヘッダ指定なし。`noindex` の指定も見つからない | `firebase.json:39-53`（`apps/app/web` と合わせ grep） |
| items は member 全員（子を含む）が読み書き可 | `firestore.rules:131-133` |
| purchases は大人の member のみ | `firestore.rules:135-137` |
| surprise は item の2つの状態に投影される。子向けは `childViewPurchaseStatus` | `functions/src/purchase-status.js:33-44`、`firebase_item_repository.dart:43-53` |
| item 文書は生の `purchaseStatus` も持ち、**子の member に対する秘密は画面表示上の制御にとどまる** | `firestore_item_model.dart:22-23`、`firestore.rules:132` |
| 予約（purchase 追加）は既存を確認せず `set` する | `firebase_purchase_repository.dart:83-90`（#134） |

追記: 上の生の `purchaseStatus` の扱いは #187 で解消した (itemは子ども向けの値だけを持つ。`items` のRulesの反映は旧アプリがなくなった後)。

## 最小公開項目

| 公開する | 公開しない |
|---|---|
| 商品名、商品URL（`http/https` のみ）、欲しい度 | 子の名前・`wanterName`・画像、memo、購入者、価格、購入状況（「予約済み」を含む）、グループ名、メンバー、各種ID |

- 対象 item は大人がリンク作成時に選ぶ。購入状況にかかわらず同じ一覧を返す（消えることで状況が分かるのを防ぐ）。
- 商品画像は出さない（人物や部屋が写りうる）。明示選択する後続案とする。
- 残余リスク: 商品名は自由記述で個人名を含みうる。商品URLに個人的な情報（公開リストのIDなど）が含まれうる。作成前に公開内容のプレビューを出す。
- 閲覧のみでは購入済みが分からず、重複は防げない。これが第2段階の理由。

## 認証要否

閲覧はリンク保持のみ（アカウント不要）。作成・失効は認証 + App Check + 大人の member。予約（第2段階）はメール等の本人確認を必須にする。

## 権限表

| 主体 | 作成 | 一覧・失効 | Webで閲覧 | 予約（第2段階） |
|---|---|---|---|---|
| owner（大人） | 可 | グループの全リンク | 可 | 可 |
| 大人 member | 可 | 自分のリンク | 可 | 可 |
| 子 member | 不可 | 不可 | URLを入手すれば可（※） | 不可・予約は見えない |
| リンク保持者 | 不可 | 不可 | 可（最小項目） | 本人確認後 |
| 期限切れ・失効後 | - | - | 不可（一律エラー） | 不可 |
| 検索bot | - | - | 内容を取得できない（noindex、JS + POST） | 不可 |

※ URL を持つ人は区別できない。そのため予約状態を出さない。

## データフロー

```
大人(アプリ) --callable--> createWebLink : token生成(128bit以上の乱数)
                            保存: webLinks/{SHA-256(token)} = groupId, itemIds, createdBy, expiresAt, revokedAt
大人 --> 親族へ URL https://<host>/w#<token>
親族ブラウザ: 静的ページ取得(tokenは送られない) --> POST {token} --> HTTP Function
              Function: hash照合・期限・失効・rate limit --> 許可項目だけ返す
```

- サーバーは token の hash のみ保存する。`webLinks` はクライアントから直接読めない（Rules は既定拒否）。
- token は URL fragment に置き、アクセスログと Referer に残さない。POST の body もログに出さない。
- 静的ページは Flutter アプリと分け、Analytics などの第三者スクリプトを入れない。
- ヘッダ: `X-Robots-Tag: noindex`、`Referrer-Policy: no-referrer`、`Cache-Control: no-store`。OGP に商品名・人名を出さない。
- 期限は既定14日。大人が即時失効できる。

## 脅威と対策

| 脅威 | 対策 | 残余 |
|---|---|---|
| URL の推測・総当たり | 128bit以上の乱数、IP単位の制限、一律エラー | 低 |
| 転送・共有端末の履歴・スクリーンショット | 最小項目、短い期限、即時失効 | 転送は防げない |
| DB 漏えい | hash のみ保存 | 内容自体は別 |
| ログ・Referer・OGPプレビュー | fragment + POST、`no-referrer`、汎用OGP | メッセージアプリが URL を保持する |
| 検索index | `noindex`、本文は POST 後に描画 | robots を無視する収集は token が必要 |
| 商品URL先への情報漏れ | `rel="noreferrer noopener"` | 先方にアクセスは残る |
| XSS（自由記述の商品名） | テキストとして描画、CSP、URL scheme 検証 | 低 |
| 費用増の攻撃 | rate limit、`maxInstances`、予算アラート | 低〜中 |

## 濫用シナリオ

1. **家族外への転送**: 商品名と欲しい度が見える。大人が失効する。
2. **子が URL を入手**: 閲覧のみなら surprise は漏れない。
3. **荒らしの大量予約（第2段階）**: 本人確認、1本人あたりの件数上限、大人による取消。
4. **他人のメールで予約（第2段階）**: 確認コード完了まで予約を確定しない。
5. **作成者が脱退・退会**: そのリンクを失効させる。

## 予約（第2段階）の条件

- create-if-absent（#134 と同じトランザクション方式）。同時予約は1件だけ成功。
- 取消用 token を本人確認済みの相手にだけ渡し、hash で保存する。大人も取消できる。
- 予約は surprise 固定。子には見せない。上記の生 `purchaseStatus` の扱いを先に解消する。
- App Check 非対応ブラウザがあるため、App Check を唯一の防壁にせず、IP・token 単位の制限と一律エラーで守る。
- 予約者の個人情報（メール等）の保持期限と削除手段を決める（#161）。

## 失効・削除

- 期限切れ・失効は即時に拒否し、文書は一定期間後に削除する（TTL の日数は未決定）。
- `webLinks` はグループ配下ではないため、グループ削除（`functions/index.js:147-162` の再帰削除）では消えない。同関数と退会・脱退の処理に削除を追加する。
- 削除された item は返さない。

## MVP工数（見積り。実績ではない）

前提: 開発者1人、閲覧のみ、日英2言語、独自ドメインなし。

| 作業 | 人日 |
|---|---|
| Functions（作成・失効・閲覧、rate limit、テスト） | 3〜5 |
| 静的 Web ページと Hosting 設定 | 2〜3 |
| アプリの作成・失効UI | 2〜4 |
| セキュリティレビュー、削除連携、運用設定 | 2〜3 |
| 合計 | 9〜15 |

予約（第2段階）は追加で 8〜15 人日（本人確認手段により大きく変わる）。

## 着手条件

- 親族向け閲覧の利用者ニーズがある。
- プライバシーポリシーと公開項目への同意表示を更新できる（#161）。
- 予約に進む場合は #134 の完了と、子の生 `purchaseStatus` の扱いの解消。

## 未確認事項

本番の Hosting 設定、利用する本人確認手段の費用、法的な要件（子どもの情報の公開）。

## #169 完了条件

最小公開項目・認証要否・権限表・データフロー・濫用シナリオ・MVP工数を上記の各章に記載した。
