# v1.2.0 の本番反映手順

状態: 手順の準備のみ (本番へは未実施)
対象: #172 の対応をまとめた PR #183

順番に意味があるため、一括の `firebase deploy` は使わない。最初に開発用プロジェクト (`--project dev`) で同じ順に試す。

## 事前確認

- [ ] CIがすべて成功している (`native_build` のAndroid / iOSを含む)
- [ ] `patrol_e2e` を手動で実行し、成功している
- [ ] Firestoreのバックアップを取得した
- [ ] `functions/` で `npm ci` を実行した
- [ ] 本番の `DART_DEFINE_JSON` に `appStoreId` がある。無いとiOSで更新案内からストアを開けない (#184)
- [ ] 本番のRemote Configの `force_update_app_version` と `latest_app_version` が、配布するアプリの版以下である。v1.2.0から実際に案内が表示され、`force_update_app_version` より古い版は操作できなくなる (#184)

## 手順

### 1. index

```sh
firebase deploy --project prod --only firestore:indexes
```

ファイルに無い既存のindexを削除するか聞かれたら「いいえ」を選ぶ。コンソールで全indexが「有効」になるまで待つ。作成中に新しいアプリを使うと、一覧の取得に失敗する。

`items.imagesPath` の単一フィールドのindex (コレクショングループ) も作成される (#190)。完了前は使われなくなった画像の削除が失敗し、画像は残る。

### 2. Functions (`v2OnPurchaseStatusChanged` と `v2OnItemCountChanged` を除く)

反映の前に、画像の参照の形式を確認する (#190)。件数の確認だけで、何も書き込まない。デプロイ前でも実行できる。

```sh
cd functions
GOOGLE_CLOUD_PROJECT=<本番のプロジェクトID> npm run request:unused-images
cd ..
```

`nonCanonical` (URL形式など、パス以外で保存された参照の数) が0でなければ、下の一覧から `v2OnItemImagesRemoved` と `scheduledDeleteUnusedImages` を外し、どちらも反映しない。定期処理の参照確認で見つけられず、使用中の画像が消える恐れがある。

```sh
firebase deploy --project prod --only \
functions:v2JoinGroup,\
functions:v2DeleteUser,\
functions:v2DeleteGroup,\
functions:scheduledRetryUserDeletions,\
functions:v2OnWriteUser,\
functions:v2OnDeleteGroup,\
functions:v2OnUpdateGroup,\
functions:v2OnCreateMessage,\
functions:onWritePurchase,\
functions:onWriteItem,\
functions:v2OnItemImagesRemoved,\
functions:scheduledDeleteUnusedImages,\
functions:scheduledBatchUpdatePurchaseStatus,\
functions:scheduledWishDateReminders
```

`v2OnPurchaseStatusChanged` は購入状況の変化を通知する。先に反映すると、手順4の予約解除まで参加者へ通知される。

反映後、`items.purchaseStatus` はイベントと毎日0時の処理で順に子ども向けの値へ置き換わる (#187)。旧アプリの大人は、絞り込みが「未購入」と「購入予定」の片方だけを含む場合、サプライズの予定が「未購入」として扱われる (商品の表示は、予定日がある予約なら今までどおり「購入予定」)。両方を含む場合と、既定の一覧は変わらない。

`v2OnItemCountChanged` も含めない。反映すると30件の登録上限が効き始めるため、「[登録数の上限を有効にする](#登録数の上限を有効にする-130-の確認後)」で別に行う。

### 3. Rules (`purchases` と `items` 以外)

`firestore.rules` の `match /purchases/{purchaseId}` と `match /items/{itemId}` の2つのブロックだけを、作業用のコピーで `9c5bcbe` の内容に戻してから反映する。この変更はcommitしない。

```sh
git show 9c5bcbe:firestore.rules   # 以前の purchases と items のブロック
firebase deploy --project prod --only firestore:rules
```

`purchases` を先に反映すると、旧アプリで他の人の予約を編集・解除する操作が拒否される。`items` を先に反映すると、旧アプリの予定日ありのサプライズ予約が失敗する。

`buyerNames` と `_ditems` を大人だけが読めるようにする変更 (#187) は、この手順で反映する。

### 4. データ移行と通知

```sh
cd functions
GOOGLE_CLOUD_PROJECT=<本番のプロジェクトID> npm run migrate:data        # 件数の確認だけ
GOOGLE_CLOUD_PROJECT=<本番のプロジェクトID> npm run migrate:data:apply
cd ..
firebase deploy --project prod --only functions:v2OnPurchaseStatusChanged
```

applyの前に、対象のプロジェクトIDと件数を確認する。移行の内容は [functions/scripts/README.md](../functions/scripts/README.md)。

`syncedStatuses` は、購入状況を子ども向けの値へ置き換える商品の数 (#187)。applyの後にもう一度 `npm run migrate:data` を実行し、0になることを確認する (実行中の旧アプリの書き込みの分は残ることがある)。

残るリスク: 移行や同期で書き換えた商品の `updateTime` から、既存のサプライズの予定を推測され得る。アプリのSDKでは見えず、次の編集で区別できなくなる。

続けて、どのほしい物からも使われていない既存の画像を予約する (#190)。手順2で `nonCanonical` が0でなかった場合は行わない。

```sh
cd functions
GOOGLE_CLOUD_PROJECT=<本番のプロジェクトID> npm run request:unused-images        # 件数の確認だけ
GOOGLE_CLOUD_PROJECT=<本番のプロジェクトID> npm run request:unused-images:apply
```

`Project` と `Bucket`、`unused` (予約する件数) を確認してからapplyする。`nonCanonical` が0でなければapplyしない (手順2)。applyは `_imageDeletionJobs` への予約だけで、画像は消さない。実際に消えるのは、7日後以降の定期処理 (毎日3時)。

### 5. 新しいアプリ

内部テストで確認してから配布する。ストアの準備は [store-release-checklist.md](store-release-checklist.md)、iOSの共有は [ios-share-extension.md](ios-share-extension.md)。

### 6. `purchases` と `items` のRules

新しいアプリが行き渡ってから、手順3で戻した部分を元に戻して反映する。`items` は、旧アプリ (v1.1.0以前) が使われなくなったことが前提。v1.1.0以前には強制アップデートが効かない (#184) ため、Analytics等で版別の利用者が一定期間0になった時、または残りの利用者の失敗を許容すると決めた時に反映する。早く反映すると、旧アプリの予定日ありのサプライズ予約が失敗する。それまでは、旧アプリが予約してから訂正されるまでの間、子どもが生の状況を読める。旧アプリが残るうちに `purchases` だけを反映する時は、`items` のブロックを戻したままにする。

```sh
git diff --exit-code firestore.rules   # 差分が無いことを確認
firebase deploy --project prod --only firestore:rules
```

## 登録数の上限を有効にする (#130 の確認後)

v1.2.0の反映とは独立した手順 (#185)。行うまでは `itemCount` が更新されず、今までどおり上限はかからない。

前提: v1.2.0の手順3 (Rules) が完了している。#130 で、購入が `group.premium` に反映されることを実機で確認済み。未確認のまま行うと、購入しても上限を解除できないグループが出る。配布済みの旧アプリにも同時に効く。

旧アプリは件数の更新と重なると、グループ名の変更が稀に失敗する。もう一度操作すれば通る。

1. 件数を確認する。`freeGroupsAtLimit` は、30件以上ある未課金グループの数。

   ```sh
   cd functions
   GOOGLE_CLOUD_PROJECT=<本番のプロジェクトID> npm run recount:items
   ```

2. トリガーを先に反映する。補正中の登録・削除も数えるため。

   ```sh
   firebase deploy --project prod --only functions:v2OnItemCountChanged
   ```

3. 既存グループを補正する。

   ```sh
   cd functions
   GOOGLE_CLOUD_PROJECT=<本番のプロジェクトID> npm run recount:items:apply
   ```

4. 確認する。
   - [ ] もう一度 `npm run recount:items` を実行し、`updated` が0になる (実行中の登録・削除の分は残ることがある)
   - [ ] 未課金グループで、30件目は登録でき、31件目は断られる
   - [ ] 上限解除済みのグループで、31件目を登録できる
   - [ ] 31件以上の未課金グループで、閲覧・編集・削除ができる

30件を超えている未課金グループは、既存のほしい物をそのまま使える。新しい登録と、そのグループへのコピー・移動だけを止める。30件未満になれば再び登録できる。

上限はアプリ側の判定で、反映まで数秒遅れる。続けて登録すると、30件をわずかに超えることがある。

戻す時は、トリガーを削除してから件数を0に戻す。

```sh
firebase functions:delete v2OnItemCountChanged --project prod
cd functions
GOOGLE_CLOUD_PROJECT=<本番のプロジェクトID> npm run recount:items -- --reset          # 件数の確認だけ
GOOGLE_CLOUD_PROJECT=<本番のプロジェクトID> npm run recount:items:apply -- --reset
```

## 反映後の確認

- [ ] Functionsのログにエラーが続いていない
- [ ] 2端末で同時に購入予定にすると、1件だけ成立する
- [ ] 購入予定・解除・購入済みが、操作者以外の大人だけに通知される
- [ ] 招待リンクから、アプリの起動前・起動中のどちらでも参加できる (iOSはTestFlight版で確認する。#191)
- [ ] 同じ端末でユーザーを切り替えると、前のユーザー宛の通知が届かない。機内モードでログアウトした場合も、通信を戻してアプリを開いた後は届かない (Android / iOSの実機。#186)
- [ ] 旧アプリで、一覧の表示・ほしい物の登録・自分の予約の編集ができる
- [ ] 内部テスト版で、任意・必須の更新案内からiOS / Androidのストアが開く。Remote Configの条件で試験端末だけ版を上げ、確認後に戻す (#184)
- [ ] 大人がサプライズで購入予定にしても、子どもの端末は変わらない。大人の「購入予定」だけの絞り込みには出る (新しいアプリ)
- [ ] 旧アプリの子どもで、一覧の表示・登録・編集ができる
- [ ] (dev) 画像を外すと `_imageDeletionJobs` に予約ができる。予約の `requestedAt` を7日以上前に書き換え、Cloud Schedulerから `scheduledDeleteUnusedImages` を手動実行すると、画像と予約が消える
- [ ] Functionsの実行サービスアカウントにStorageの削除権限がある (未確認)

## 戻し方

- Functions / Rules: 反映前のcommitから、対象だけを指定して反映し直す。通知だけを止める時は `firebase functions:delete v2OnPurchaseStatusChanged --project prod`。
- データ移行: 自動では戻せない。手順前のバックアップから、対象のデータを確認して戻す。
- index: 残しても動作に影響しない。
- 画像の削除: `firebase functions:delete scheduledDeleteUnusedImages --project prod` で止まる。予約した削除の取りやめは、`_imageDeletionJobs` の文書を消す。削除済みの画像は戻せない。
- 購入状況の分離 (#187): 正は `purchases` なので状況は失われない。`items` のRulesを反映済みなら先に戻し、次にFunctionsを戻す。以前の `scheduledBatchUpdatePurchaseStatus` が次の0時に生の値を書き直す (急ぐ時はコンソールから実行する)。新しいアプリは戻した後も動くが、サプライズは再び子どもから読める。

## 後の版で行うこと

- `items.purchaseStatus` の項目の除去 (#187)。v1.1.0以前には強制アップデートが効かない (#184)。条件は、Analytics等で版別の利用者が一定期間0になった時、または残りの利用者の失敗を許容すると決めた時。除去すると、残る旧アプリは一覧全体が開けなくなる。対象は、アプリの書き込み2か所、Functionsの同期、Rules、`purchaseStatus` のindex 20個、既存データの削除 (`FieldValue.delete()`)。子ども向けと同じ値なので急がない。
