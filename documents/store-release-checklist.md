# ストア文面と公開チェックリスト

状態: 文案と手順の準備のみ(ストア・コンソールは未確認、公開操作は未実施)
対象Issue: #162
調査日: 2026-12-23
調査時commit: 9c5bcbe

## 現状と未確認

| 項目 | 内容 |
|---|---|
| 版 | `1.1.0+44`(`apps/app/pubspec.yaml:4`) |
| Git tag | 最新は `v1.1.0+44`。tag作成は `.github/workflows/build_and_publish.yml:73-77` |
| GitHub Release | 最新のReleaseオブジェクトは `v1.0.10`(2025-11-22)。1.1.0系は一覧に無い(2026-12-23、GitHub REST APIで確認) |
| 自動配布 | Android は Play の内部テスト、iOS は App Store Connect の内部テストまで。製品版への公開は自動化されていない(同 workflow) |
| 対応OS | Android `minSdk=35` / `targetSdk=36`(`apps/app/android/app/build.gradle.kts:91-92`)。iOS 15.0以上(`apps/app/ios/Runner.xcodeproj/project.pbxproj:663`) |
| 現在のストア文面・スクリーンショット・掲載設定 | 未確認(リポジトリに無い) |
| プライバシーポリシーURL | アプリ内のリンクは `packages/application/lib/src/common/config/url_config.dart:9-11`。ストアの登録値と本文は未確認 |
| サポートURL | 問い合わせフォームは同 `:5-7`。ストアに登録するURLは未確認(下表は空欄) |
| 広告 | 依存・コードの検索で広告SDK(`admob` / `google_mobile_ads` / `AD_ID`)は見つからない |

| ストア項目 | 値 |
|---|---|
| プライバシーポリシーURL | |
| サポートURL | |
| マーケティングURL | |

iOS の共有シートへの表示は、署名の設定を含む有効化が別に必要(未実施)。手順と実機の確認項目は [ios-share-extension.md](ios-share-extension.md)。有効になるまで、ストア文面に iOS の共有は書かない。

## 説明文案

実装済みの機能だけを書く。文字数の上限は入力時に各ストアの画面で確認する(未確認)。

### 日本語

短い説明:

> 子どもの「ほしいもの」を家族でシェア。大人だけの購入メモでサプライズも。

本文:

> 「これほしい！」は、子どもの「ほしいもの」を家族や親族で共有するアプリです。
>
> ・名前、写真、URL、メモを添えて「ほしいもの」を登録
> ・「ほしい人」や「ほしい度」「ほしい日」を記録
> ・グループをつくり、共有リンクやQRコードで家族を招待
> ・「買う予定」「買った」を記録。サプライズ設定で子どもには内緒にできます
> ・購入の記録をふりかえり画面で確認
> ・ほしい日が近づくと通知(希望する人のみ)

### English

Short description:

> Share your kids' wish lists with family, and keep gift plans secret from them.

Full description:

> Kore Hoshii helps families and relatives share what the children are wishing for.
>
> - Add wishes with a name, photos, URLs and notes
> - Record who wants it, how much they want it, and by when
> - Create a group and invite family with a link or QR code
> - Track purchase plans and purchases; adults can keep them a surprise from children
> - Look back on past purchases
> - Optional reminders as the wished-for date approaches

公開前の確認事項:

- QRコード、通知、写真登録を実機で確認する。Web版は一部機能(課金など)が未対応。
- 英語の表示名は現在のストア掲載に合わせる(上の名称は仮)。

### 上限の有効性を確認してから掲載

次の段落は、無料の30件上限(`packages/application/lib/src/item/config/item_config.dart:10`)が本番で実際に効くことと、購入で解放されることを #130 で確認できるまで、上の本文に入れない。

| 日本語 | English |
|---|---|
| 無料では1グループにほしいものを30個まで登録できます。アプリ内購入で上限を解放できます。 | Free groups can hold up to 30 wishes. An in-app purchase removes the limit. |

### 1.2で有効にするブロック(実装完了後にだけ追記)

公開版に入っていない間は載せない。「追加予定」も書かない。

| 条件 | 日本語 | English |
|---|---|---|
| 共有からの登録(#142〜#145) | ・他のアプリから商品ページを共有して、ほしいものを登録 | - Add a wish by sharing a product page from another app |
| ほしい人で絞り込み(#152〜#154) | ・「ほしい人」で一覧を絞り込み | - Filter the list by who wants it |
| 購入予定の予約 | ・購入予定を登録して、重複して買うのを防ぐ | - Reserve a purchase to avoid buying the same gift twice |

予約の文言は、二重予約の防止(#134)を確認してから使う。

## 公開前チェックリスト

### 共通

- [ ] 版番号とbuild番号が配布物と一致する
- [ ] 内部テスト版で主要動線(登録、招待、参加、購入記録、通知、課金)を実機確認する
- [ ] 旧版アプリが同じサーバー(Rules / Functions)で動くことを確認する
- [ ] `documents/privacy-inventory.md` の照合表を埋め、申告とポリシーを一致させる
- [ ] 文案は、公開する版に入っている機能だけにする
- [ ] 子ども向けの年齢レーティング・対象年齢の申告を確認する(子ども利用者がいる)
- [ ] DebugViewで各イベントとscreen_viewを確認し、ID・URL・商品名がないことを見る。Androidは `adb shell setprop debug.firebase.analytics.app <applicationId>`(終わったら `.none.`)、iOSは起動引数 `-FIRDebugEnabled`(終わったら `-FIRDebugDisabled`)。debugビルドでは `--dart-define=analyticsDebug=true` も必要
- [ ] Web: GA4の拡張計測の「ブラウザの履歴イベントに基づくページの変更」を無効にし、`page_location` にIDがないことを通信で確認する
- [ ] ストアのレビュー依頼(大人・初回起動から7日以上・作成か購入予定が3回以上)が出ることを、Androidの内部テスト配布で確認する。iOSはTestFlightでは表示されないため、本番版でのみ確認できる

### iOS(App Store Connect)

- [ ] App Privacy の回答を照合表と一致させる
- [ ] Privacy Manifest と必要理由APIの警告が無いことをアップロード結果で確認する
- [ ] Sign in with Apple、課金、通知、Universal Linksを本番署名で確認する
- [ ] 審査用の説明(匿名開始、グループ招待の試し方)を書く
- [ ] 対応端末表記と最小OS(15.0)を確認する

### Android(Play Console)

- [ ] Data safety を照合表と一致させる
- [ ] マージ後のManifestに `com.google.android.gms.permission.AD_ID` が入るか確認する(Analytics由来の可能性)。「広告を含むか」「広告ID」の回答を合わせる
- [ ] 広告が無いことをPlay Consoleの掲載でも確認する
- [ ] `minSdk=35`(Android 15以上)で対応端末が大きく限られる。意図を確認し、説明の端末表記を決める
- [ ] 権限(カメラ、写真、ストレージなど)の申告を確認する
- [ ] App Check(Play Integrity)が本番版で通ることを確認する

## スクリーンショット指示

- 架空の家族・商品のデータを使う。実在の名前、写真、招待URL・QRコード、メールを写さない。
- 順番: ①一覧 ②作成(写真・URL) ③詳細と購入記録(大人の画面) ④グループ招待(QRは伏せる) ⑤ふりかえり。
- 日本語と英語を同じ構成で撮る。1.2のブロックを有効にするときだけ、該当画面を足す。
- 必要な端末サイズと枚数は各ストアの入力画面で確認する(未確認)。

## GitHub Release手順(人が実行する)

1. 公開する版のtagがあることを確認する: `git ls-remote --tags origin`。
2. 下書きを作る(例)。tagと前版は対象に合わせる。

   ```sh
   gh release create "v1.1.0+44" --verify-tag --draft \
     --title "v1.1.0+44" --generate-notes --notes-start-tag "v1.0.10"
   ```

3. 生成された本文を利用者向けに直す。内部的な変更、個人情報、秘密情報を載せない。
4. ストアで公開が始まったことを確認してから下書きを公開する。
5. 下の版対応表に記入する。

## 版対応表

| 版 | tag | GitHub Release | Play 公開日 | App Store 公開日 | 文面の更新 |
|---|---|---|---|---|---|
| 1.0.10 | v1.0.10 | あり(2025-11-22) | 未確認 | 未確認 | |
| 1.1.0+44 | v1.1.0+44 | なし | | | |
| 1.2.x | | | | | |

未完了: ストアの現状確認、申告の照合、Release作成、公開。
