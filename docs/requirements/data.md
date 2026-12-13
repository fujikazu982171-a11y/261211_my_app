# データ項目と ER 図

元の資料：[要件定義](../requirements.md) ／ [機能要件](functions.md)

この資料は、「アプリが何を保存するか」を決めたものです。

## 1. 用語

| 用語 | 意味 |
|---|---|
| テーブル | データを保存する表。Excel のシートに近い |
| カラム | テーブルの列（項目） |
| 主キー（PK） | 1件ずつを区別するための番号 |
| 外部キー（FK） | 別のテーブルの1件を指す番号 |
| ER 図 | テーブルと、テーブルどうしの関係を表した図 |
| NULL | 値が入っていない状態 |

## 2. テーブルの一覧

| テーブル | 内容 |
|---|---|
| users | 利用者のアカウント |
| sessions | ログインしている状態（認証ジェネレーターが作る） |
| production_records | 生産量の記録 |

## 3. ER 図

```mermaid
erDiagram
  users ||--o{ sessions : "ログインする"
  users ||--o{ production_records : "登録する"

  users {
    integer id PK
    string name "表示名"
    string email_address UK "ログインID"
    string password_digest "暗号化したパスワード"
    datetime created_at
    datetime updated_at
  }

  sessions {
    integer id PK
    integer user_id FK
    string ip_address
    string user_agent
    datetime created_at
    datetime updated_at
  }

  production_records {
    integer id PK
    date recorded_on "日付"
    string product_type "種類"
    string size "規格"
    integer quantity "個数"
    integer grams "グラム数"
    integer user_id FK "登録した人"
    datetime created_at
    datetime updated_at
  }
```

線の `||--o{` は「1人の利用者に、0件以上のデータがある」という関係（1対多）を表します。
UK は、同じ値を2件登録できないという決まりです。

## 4. テーブルの項目

`created_at`（作った日時）と `updated_at`（直した日時）は、Rails が自動で記録します。

### users

| カラム | 内容 | 型 | 空にできるか | 決まり |
|---|---|---|:-:|---|
| id | 番号 | 整数 | × | 自動で付く |
| name | 表示名 | 文字列 | × | 例：Aさん |
| email_address | メールアドレス | 文字列 | × | 重複できない |
| password_digest | パスワード | 文字列 | × | ハッシュ化（元に戻せない形に変換）して保存する |

### sessions

| カラム | 内容 | 型 | 空にできるか |
|---|---|---|:-:|
| id | 番号 | 整数 | × |
| user_id | ログインしている利用者 | 整数 | × |
| ip_address | 接続元のネット上の住所 | 文字列 | ○ |
| user_agent | 使っている端末やブラウザの情報 | 文字列 | ○ |

### production_records

| カラム | 内容 | 型 | 空にできるか | 決まり |
|---|---|---|:-:|---|
| id | 番号 | 整数 | × | 自動で付く |
| recorded_on | 日付 | 日付 | × | 未来の日付は不可 |
| product_type | 種類 | 文字列 | × | 下の表の値だけ |
| size | 規格 | 文字列 | × | 下の表の値だけ |
| quantity | 個数 | 整数 | ○ | 端数のときは空。それ以外は1〜999 |
| grams | グラム数 | 整数 | × | 端数は1〜99,999。それ以外は「規格 × 個数」の結果 |
| user_id | 登録した人 | 整数 | × | users の id |

選択肢の値

| カラム | 保存する値 | 画面の表示 | 1個のグラム数 |
|---|---|---|---|
| product_type | mix | ミックス | － |
| product_type | lettuce | レタスのみ | － |
| size | g250 | 250g | 250 |
| size | g500 | 500g | 500 |
| size | sample | サンプル（50g） | 50 |
| size | fraction | 端数 | －（直接入力） |

## 5. 設計の考え方

- **グラム数は、計算した結果も保存する**：一覧や合計では grams を足すだけで済み、端数も同じように扱える
- **合計は保存しない**：表示するたびに記録から計算する。編集や削除をしても、合計がずれない
- **管理者かどうかの項目は作らない**：アプリの画面でできることに、2人の差がないため
- **種類カラムの名前は product_type**：Rails では `type` という名前に特別な意味があり、使えないため

## 6. 未決事項

この資料で新しい未決事項はありません。
DB（データベース：データを保存するソフト）は PostgreSQL を使います（[技術選定](../tech-selection.md)）。
