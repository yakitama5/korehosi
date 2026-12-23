# 2026年12月のSDK・依存更新

[#182](https://github.com/yakitama5/korehosi/issues/182)の段階1・2。段階3は末尾のIssue案として分離した。

## 更新内容

### 段階1: SDK

- Flutter 3.47.9から3.50.4へ更新し、Dartの最低バージョンを3.14.4に揃えた。`melos.command.bootstrap`の下限も同じ値にした（片方だけだと`melos bootstrap`が各pubspecを古い下限へ戻す）。
- 依存を互換の範囲で更新した。`flutter_branch_sdk` 9.4.0（ネイティブSDKの更新とiOSのリンク受信処理の変更を含む）と`google_sign_in_ios` 6.4.1も含まれる。招待リンクに関わるため、iOS実機での確認が必要。
- `apps/app/test/main_compile_test.dart`を追加した。ほかのテストは`main.dart`を読み込まないため、起動部分だけで使う依存のコンパイル失敗を検出できなかった。
- Nativeのビルド検証を`.fvmrc`と各`pubspec.yaml`の変更でも実行するようにした。

### 段階2: 依存

- melos 8.11.1: `run`と`exec`の併記が設定エラーになったため`exec.command`へ移した。CDで入れる版も8.11.1に固定した。複数パッケージが対象のscript（`gen:slang`、`test:ci`など）は、非対話の環境では`melos run <script> --no-select`で実行する。
- `purchases_flutter` 12.6.0: CocoaPods配布が終わりSwiftPMが必須（本アプリは有効化済み）。
- `app_settings` overrideを9.1.0へ更新。
- `patrol` 4.12.0に合わせてPatrol CLIを4.10.0へ更新（公式の互換表で、CLI 4.7.0以降とpatrol 4.9.0以降の組合せであることを確認）。
- Cloud Functions: firebase-admin 14.7.0、firebase-functions 7.4.1、eslint 10.17.0などへ更新。`overrides`の下限を勧告の修正版に揃えた。詳細は[Functions README](../functions/README.md)を参照。

## 一時的な対処

| 対処 | 理由 | 解除条件 |
|---|---|---|
| `packages/designsystem`で`macos_ui: ^2.2.2`を直接指定 | `adaptive_dialog` 2系が使う`macos_ui` 2.0.0は3.50でコンパイルできない | `adaptive_dialog` 3への更新（段階3） |
| `third_party/device_preview` | 最新の3.0.0が3.50でコンパイルできない | 上流の修正版。`PATCHES.md`を参照 |
| `analysis_options.yaml`の`deprecated_member_use: ignore` | 内蔵Material/Cupertino/localizationsの非推奨が204件出る（追加前に全件を確認し、ほかの非推奨は1件で、コードを直した） | 段階3の移行で削除する |
| `app_settings`のoverride | `reactive_image_picker` 8.0.1が6系を要求する | `reactive_image_picker`の制約の更新 |

## 最新版を選べない依存

- `build_runner` 2.17.2は`build` 5を要求するが、`slang_build_runner` 4.19.0は`build` 5未満。
- `cross_file` 0.4.1は、`image_picker`や`share_plus`などが0.3系を要求する。
- `flutter_rating_bar` 5は、`reactive_flutter_rating_bar`が4系を要求する。
- `flutter_local_notifications` 23とFirebase Core 5系は、`fcm_config`の制約により据え置く。
- `reactive_forms` 18.2.0 / `reactive_forms_annotations` 8.0.1は[前回](dependency-update-2026-11.md)と同じ理由で固定する。
- `material_color_utilities`と`test`は、SDKの指定（`test_api` 0.7.14など）に従う。
- 段階3でまとめて上げる依存は、下の案2を参照。

## 検証

- 全workspaceのコード生成、`flutter analyze`は指摘0件。
- Flutterのテストはゴールデンを更新せずに全件成功。
- Cloud Functionsはlintと単体テスト123件が成功、`npm audit`は0件。ルールテストは63件中62件成功。Storageへの画像アップロードの1件は、この更新より前から検証環境で失敗する。
- Webのリリースビルド成功（公開E2E用設定）。
- melos 8.11.1で`bootstrap`、`gen:slang`、`gen:build`、`test:ci`が成功。`build:app:android` / `build:app:ios`は`flutter build`の起動まで確認した（秘密情報とSDKがないためビルドは失敗する）。

### 未検証

- 署名付きのリリースビルドと実機。未署名のAndroid / iOSビルド(`native_build`)とAndroidの`patrol_e2e`は、CIで成功済み(`45060eb`)。iOSの`patrol_e2e`は未実行。
- `apps/app/ios`の`Package.resolved`はXcodeでしか更新できないため、CIのiOSビルドで解決された結果を取り込んだ。
- 署名付きリリースビルド、実機のサインイン・通知・課金・招待・画像。
- iOS実機の招待リンク（アプリ未起動からのcold起動と、起動中のwarm受信の両方）。
- Cloud Functionsの本番へのデプロイと、デプロイ後のログの確認。

## 段階3のIssue案

### 案1: `🔧 Firebase Core 5系へ更新し、fcm_configの依存を外す`
> **背景**: #182の段階3から分離。`fcm_config` 3.6.5が `firebase_core <5.0.0` を要求するため、FlutterFireを4系に据え置いている。上流のWeb不具合のため、修正版を `third_party/fcm_config` に置いている。
>
> **やること**
> - [ ] 方式を決める: (A) `firebase_messaging` と `flutter_local_notifications` を直接使う / (B) 同梱版の制約と実装を更新する。推奨はA(同梱版の保守をなくせる)
> - [ ] FlutterFireをCore 5系へ揃える(Apple SDK 13 / Android BoM 35)
> - [ ] Aの場合、`flutter_local_notifications` 23への更新を合わせて判断する
> - [ ] `third_party/fcm_config` とoverrideを削除する(Aの場合)
>
> **守る動作**: 前面での表示、背面・終了状態からのtapで正しいグループの詳細へ移動、通知の送信者本人への非表示、権限の要求、Webで通知初期化が失敗しても起動する、AndroidのチャンネルIDを変えない(利用者の設定が消えるため)
>
> **完了条件**
> - [ ] 上の動作をテストし、iOS/Android実機で確認する
> - [ ] iOS/Androidのリリースビルド、Patrol、Webビルドが成功する
> - [ ] iOS・Androidの最低OSの変化を記録する
>
> **対象外**: 通知の種類の追加、material_uiへの移行

### 案2: `🔧 material_ui / cupertino_uiへ移行し、非推奨の一時抑止を外す`
> **背景**: #182の段階3から分離。Flutter内蔵のMaterial/Cupertinoが非推奨になり、解析で204件出る(2026-12-23時点)。#182では `deprecated_member_use` を一時的に無視している。他の非推奨も見えなくなるため、長く残さない。
>
> **まとめて上げる依存**: go_router 18、adaptive_dialog 3、animations 3、cached_network_image 4、dynamic_color 2、flutter_slidable 5、google_fonts 9、introduction_screen 5、shimmer 4、alchemist 0.15
>
> **やること**
> - [ ] 各パッケージの移行手順を確認し、ThemeやNavigatorが新旧で混ざらない順番を決める(内蔵版とmaterial_uiのThemeは別の型になる見込み。要確認)
> - [ ] `package:flutter/material.dart` / `cupertino.dart` のimportとlocalizationsのdelegateを置き換える
> - [ ] `analysis_options.yaml` の `deprecated_member_use: ignore` を削除する
> - [ ] `macos_ui` の下限、`third_party/device_preview` が不要になったかを確認し、不要なら削除する
>
> **完了条件**
> - [ ] 解析0件(抑止なし)、全テスト成功。ゴールデンの差は画像を確認して更新する
> - [ ] リンク・通知・共有・招待の画面遷移テストが成功する(go_router 18)
> - [ ] iOS/Androidのリリースビルド、Patrol、Webビルドが成功し、主要画面を実機で確認する
>
> **対象外**: デザインの変更、Firebase Core 5系
