# DB設計

## ✅技術選定

当アプリでは、`App Check`をはじめとしたFirebaseのサービスを多用しており、
一つのサービスに集約するため、`Cloud Firestore`を採用する

Firestoreのドキュメント構造は下記の通り

## 📁ドキュメント構造

### users/{userId}

ユーザー情報を保持するコレクション

`userId`は`Firebase Authentication`で認証した `uid`と同一の値を利用

| Field        | Type          | Description          | Sample              |
| ------------ | ------------- | -------------------- | ------------------- |
| id           | string        | サロゲートキー(UUID) | XXXX (UUID)         |
| name         | string?       | 名前                 | サンプル 太郎       |
| ageGroup     | string        | こども or おとな     | child               |
| joinGroupIds | array<string> | 参加グループのID配列 | XXXX, YYYY          |
| createdAt    | Timestamp     | 作成日時             | 1987-12-01 00:00:00 |
| updatedAt    | Timestamp     | 更新日時             | 1987-12-01 00:00:00 |

### _dusers/{userId}

削除(退会)したユーザー情報を保持するコレクション

`users`コレクションと**SameID構造**で、構成も完全に一致するため割愛

### groups/{groupId}

所属するグループを保持するコレクション

| Field     | Type          | Description                  | Sample              |
| --------- | ------------- | ---------------------------- | ------------------- |
| id        | string        | サロゲートキー(UUID)         | XXXX (UUID)         |
| name      | string        | グループ名(1〜40文字)        | サンプルグループ    |
| ownerUid  | string        | グループを作成したユーザーID | YYYY                |
| joinUids  | array<string> | 参加中のユーザーID配列       | XXXX, YYYY          |
| itemCount | number?       | 登録された欲しい物の数。`v2OnItemCountChanged` が実数を数えて反映する | 10                  |
| premium   | boolean       | プレミアムグループフラグ     | true                |
| createdAt | Timestamp     | 作成日時                     | 1987-12-01 00:00:00 |
| updatedAt | Timestamp     | 更新日時                     | 1987-12-01 00:00:00 |

### _dgroups/{groupId}

削除したグループ情報を保持するコレクション

`groups`コレクションと**SameID構造**で、構成も完全に一致するため割愛

### groups/{groupId}/items/{itemId}

欲しい物を保持するサブコレクション

| Field      | Type           | Description          | Sample                     |
| ---------- | -------------- | -------------------- | -------------------------- |
| id         | string         | サロゲートキー(UUID) | XXXX (UUID)                |
| name       | string?        | 欲しい物の商品名     | ジャングルジム             |
| imagesPath | array<string>? | 画像配列             | image.png, hoge.png        |
| wishRank   | number?        | 欲しい度(5段階評価)  | 1                          |
| wishSeason | string?        | ほしい時期           | クリスマス                 |
| wanterName | string?        | 欲しい人の名前       | 子供                       |
| urls       | array<string>? | URL配列              | http://***                 |
| memo       | string?        | メモ                 | おばあちゃんに買ってほしい |
| createdAt  | Timestamp      | 作成日時             | 1987-12-01 00:00:00        |
| updatedAt  | Timestamp      | 更新日時             | 1987-12-01 00:00:00        |
| childViewPurchaseStatus | string | 子どもに見せてよい購入状況 | notPurchased |
| purchaseStatus | string     | 旧アプリ用。`childViewPurchaseStatus` と常に同じ値 | notPurchased |

子どもも読めるため、`items`には大人用の購入状況を保存しない。大人の状況は`purchases`から求める。

### groups/{groupId}/_ditems/{itemId}

削除した欲しい物情報を保持するコレクション

`items`コレクションと**SameID構造**で、構成も完全に一致するため割愛

以前の購入状況が残っている可能性があるため、大人だけが読める。

### groups/{groupId}/purchases/{purchaseId}

欲しい物の購入情報を保持するコレクション

`items`コレクションとSameID構造とする

購入状況は、ドキュメントなしが未購入、`sentAt`ありが購入済、それ以外が購入予定

ほしい人は保存しない。ふりかえりの「ほしい人」の絞り込みは、`items`の`wanterName`で商品を選び、同じIDの購入情報を集計する

| Field     | Type       | Description                                | Sample              |
| --------- | ---------- | ------------------------------------------ | ------------------- |
| id        | string     | サロゲートキー(UUID)                       | XXXX (UUID)         |
| name      | string     | 欲しい物の商品名                           | ジャングルジム      |
| surprise  | boolean    | サプライズフラグ、子供にヒミツにするか否か | true                |
| price     | number     | 値段                                       | 1000                |
| planDate  | Timestamp? | 購入予定日 (任意、状況の判定には使わない)  | 1987-12-01 00:00:00 |
| sentAt    | Timestamp? | 欲しい物を渡した日 (入力で「購入済」)      | 1987-12-01 00:00:0  |
| buyerName | string     | 購入した人の名前                           | サンプル 太郎       |
| memo      | string     | メモ                                       | メモ                |
| createdAt | Timestamp  | 作成日時                                   | 1987-12-01 00:00:00 |
| updatedAt | Timestamp  | 更新日時                                   | 1987-12-01 00:00:00 |

### groups/{groupId}/_dpurchases/{purchaseId}

欲しい物の購入情報を保持するコレクション

`purchases`コレクションと**SameID構造**で、構成も完全に一致するため割愛

### groups/{groupId}/wanterNames/{nameId}, buyerNames/{nameId}

入力された人名の候補。Functionsだけが書き込む。
`buyerNames`は、サプライズの予約で増えた名前から子どもが気づけるため、大人だけが読める。

### groups/{groupId}/participants/{userId}

グループに参加している利用者を保持するコレクション
セキュリティルールの都合上、**グループ内の利用者情報を参照する場合はこちらを参照**する

`users`コレクションと**SameID**だが、グループ内に公開する次の項目だけをFunctionsが投影する。
`users`の内容が不正な場合や、グループの`joinUids`に含まれない場合は作成・更新しない。

| Field           | Type      | Description                  | Sample              |
| --------------- | --------- | ---------------------------- | ------------------- |
| id              | string    | ユーザーID                   | XXXX                |
| ageGroup        | string    | 年齢区分(`child`/`adult`)    | adult               |
| name            | string?   | ユーザー名                   | 山田                |
| createdAt       | Timestamp | 作成日時                     | 1987-12-01 00:00:00 |
| updatedAt       | Timestamp | 更新日時                     | 1987-12-01 00:00:00 |
| sourceUpdatedAt | Timestamp | 投影元の更新日時(順序の判定) | 1987-12-01 00:00:00 |

### shareLinks/{shareLinkId}

グループへの招待リンクを保持するコレクション
セキュリティルールの都合上、**作成は所属グループのみ、参照はID指定のみ、更新不可**。

| Field     | Type      | Description            | Sample              |
| --------- | --------- | ---------------------- | ------------------- |
| id        | string    | サロゲートキー(UUID)   | XXXX (UUID)         |
| groupId   | string    | グループID             | XXXX (UUID)         |
| validDays | number    | リンクの有効期間(日数) | 3                   |
| createdAt | Timestamp | 作成日時               | 1987-12-01 00:00:00 |
| updatedAt | Timestamp | 更新日時               | 1987-12-01 00:00:00 |

### users/{userId}/fcmTokens/{token}

プッシュ通知用のFCMトークンを保持するコレクション

ログアウト時に、アプリがその端末のドキュメントだけを削除し、端末のトークンも無効にする。通信できない場合は、次の起動時か前面復帰時にトークンを無効にする。残ったドキュメントは、次の通知の送信時にFunctionsが削除する。

| Field     | Type      | Description | Sample              |
| --------- | --------- | ----------- | ------------------- |
| token     | string    | FCMトークン | XXXX                |
| createdAt | Timestamp | 作成日時    | 1987-12-01 00:00:00 |
| updatedAt | Timestamp | 更新日時    | 1987-12-01 00:00:00 |

### groups/{groupId}/messages/{messageId}

グループに対する通知メッセージを保持するコレクション

| Field     | Type      | Description          | Sample              |
| --------- | --------- | -------------------- | ------------------- |
| id        | string    | サロゲートキー(UUID) | XXXX (UUID)         |
| title     | string    | 通知タイトル         |                     |
| body      | string    |                      |                     |
| event     | string    |                      |                     |
| target    | string    |                      |                     |
| createdAt | Timestamp | 作成日時             | 1987-12-01 00:00:00 |
| updatedAt | Timestamp | 更新日時             | 1987-12-01 00:00:00 |

### _imageDeletionJobs/{sha256(path)}

使われなくなった商品画像の削除の予約。Functionsと補正スクリプトだけが読み書きする(クライアントは不可)。
予約から7日後以降の定期処理で、どのほしい物も参照していなければ画像を削除し、予約も消す。

| Field       | Type      | Description       | Sample                    |
| ----------- | --------- | ----------------- | ------------------------- |
| path        | string    | Storageの画像パス | group/XXXX/item/YYYY/ZZZZ |
| requestedAt | Timestamp | 予約日時          | 1987-12-01 00:00:00       |
