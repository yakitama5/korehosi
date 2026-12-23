# iOS の Share Extension を有効にする手順

状態: ソースと追加スクリプトのみ(Apple Developer の設定・署名・実機は未実施)
対象Issue: #145
契約: [ADR 0001](adr/0001-external-share-receiving.md)

## 現状

コミット済みの Xcode プロジェクトと本体の entitlements には、Share Extension を含めていない。このままでは iOS の共有シートに表示されず、アプリの共有受信は何も受け取らない。

含めない理由: Extension の target と App Group を加えると、それを許可した provisioning profile がそろうまで `Build and Publish` の iOS 署名が失敗する。

| 対象 | 場所 |
|---|---|
| Extension のソースと設定 | `apps/app/ios/ShareExtension/` |
| 本体側の受け口 | `apps/app/ios/Runner/IncomingShareChannel.swift`、`AppDelegate.swift`(`INCOMING_SHARE` の時だけ登録) |
| プロジェクトへの追加 | `apps/app/ios/scripts/add_share_extension.rb` |
| コンパイルと組み込みの確認 | `.github/workflows/native_build.yaml` が CI 上だけでスクリプトを適用し、シミュレータ向けにビルドする |

## 有効にする手順

1. Apple Developer で次を設定する。本体の profile は作り直しになる見込み。
   - App Group `group.com.yakuran.familyWishList` を作る(開発版は `group.com.yakuran.familyWishList.dev`)。
   - 本体の App ID で App Groups を有効にし、この Group を割り当てる。
   - Extension の App ID `com.yakuran.familyWishList.ShareExtension`(開発版は `.dev.ShareExtension`)を作り、同じ Group を割り当てる。
2. スクリプトを実行し、差分を確認してコミットする。

   ```sh
   gem install xcodeproj -v 1.28.1
   ruby apps/app/ios/scripts/add_share_extension.rb apps/app/ios
   ```

   保存時に xcodeproj が既存の行も並べ替えるため、`project.pbxproj` の差分は実際の追加より大きく見える。追加されるのは Extension の target、Embed の工程(`Thin Binary` より前)、本体の依存・ソース・`INCOMING_SHARE` フラグと、2つの entitlements の App Group。
3. `Native Build` が成功することを確認し、`Build and Publish` を `platform=ios`、`bump=none` で実行する。
   - `app-store-connect fetch-signing-files` は、指定した bundle ID に続く Extension の ID の profile も取得する想定(実際の取得は未検証)。
   - 出力される `export_options.plist` に、本体と Extension の2つの ID があることを確認する。
4. 戻す場合は、手順2のコミットを revert する。

## Privacy Manifest

Extension は App Group の自分のファイルを読み書きするだけで、UserDefaults やファイルの更新日時を読まず、データの収集も通信もしない。理由の申告が必要な API は使わない見込み。提出時の Apple の検査結果で確認する。

## 実機の確認項目(すべて未実施)

| 項目 | 確認する内容 |
|---|---|
| 共有元 | Safari のページ、テキストを選択した共有 |
| 画面 | 共有シートの名前とアイコン、[続ける]後の案内、[キャンセル]で何も残らない |
| 不正な入力 | URL のないテキストで、アプリを開くと案内が出る |
| 画像 | 写真を1枚共有し、アプリを開くと画像入りの作成フォームが開く。HEIC と大きい写真でも Extension が落ちない |
| 連続共有 | 続けて2件共有すると、新しい方が作成フォームに出る |
| 起動状態 | 未起動、前面、背面からの復帰、端末の再起動後の初回 |
| 認証 | 未ログインで共有した内容が、ログイン後に開く |
| リソース | Extension がメモリの上限で終了しない |
