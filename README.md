# 生産量管理アプリ

水耕栽培レタスの出荷量を記録し、表・グラフ・合計グラム数で確認するアプリです。
スクール初級編の最終課題として作っています。

要件にある機能はすべて作り、Render で公開しています：https://lettuce-log.onrender.com
（15分使わないと止まるため、久しぶりに開くと表示まで1分ほどかかります）

## できること

2人で使うアプリで、ログインした人だけが見られます。iPhone で入力しやすい画面にしています。

| 画面 | できること |
|---|---|
| 登録 | 日付・種類（ミックス／レタスのみ）・規格（250g／500g／サンプル50g／端数）を選んで記録する。グラム数は自動で計算する |
| 一覧 | 記録を新しい順に見る（50件まで）。種類・規格・期間で絞り込む |
| 編集 | 記録を直す、削除する（削除の前に確認する） |
| 合計 | 日別・月別のグラム数を、種類ごとと全体で見る |
| グラフ | 日別・月別の推移と、種類別の割合を見る |

### 動作の様子

https://github.com/user-attachments/assets/4efb022b-d4d8-44a2-b097-24f670f1e277

## 起動方法

WSL の Ubuntu で開発します。Ruby の版は `.ruby-version`、使う部品は `Gemfile` で決めています。

### 最初の1回だけ

1. 部品を入れる：`sudo apt install build-essential rustc libssl-dev libyaml-dev zlib1g-dev libffi-dev libgmp-dev git curl postgresql libpq-dev`
2. [mise](https://mise.jdx.dev/) を入れ、Ruby を入れる：`mise use -g ruby@4.0.10`
3. データベースの利用者を作る：`sudo -u postgres createuser --createdb "$USER"`
4. Ubuntu 側のフォルダに clone して、`bin/setup --skip-server` を実行する

### 毎回

```
bin/dev
```

ブラウザで http://localhost:3000 を開きます。止めるときは `Ctrl + C` です。

PostgreSQL が止まっている場合は、`sudo service postgresql start` を実行します。

### アカウントを作る

登録画面はありません。アカウントは seed（最初のデータを登録する仕組み）で作ります。

1. プロジェクトのフォルダに `.env` というファイルを作り、次の内容を書く（値は自分のものに変える）

```
USER_A_NAME='Aさん'
USER_A_EMAIL='a@example.com'
USER_A_PASSWORD='ここにパスワード'
USER_B_NAME='Bさん'
USER_B_EMAIL='b@example.com'
USER_B_PASSWORD='ここにパスワード'
```

2. `set -a; source .env; set +a; bin/rails db:seed` を実行する

パスワードを変えるときは、`.env` を直して、もう一度 2 を実行します。`.env` は Git に登録されません。

### 確認の命令

| 命令 | 内容 |
|---|---|
| `bin/rails test` | テスト |
| `bin/rubocop` | 書き方の確認 |
| `bin/brakeman` | 安全性の確認 |

## 公開の手順

アプリは Render、データベースは Neon に置きます（どちらも無料プラン、地域は Singapore）。

### 最初の1回だけ

1. Neon でプロジェクトを作り、**Connect** を押す。**Connection pooling** をオフにして、接続先をコピーする
   - オフにするのは、データベースの表を更新する処理が、直接の接続を必要とするため
2. Render で **New** → **Web Service** を選び、このリポジトリを選んで、次のように設定する

| 項目 | 値 |
|---|---|
| Language | `Ruby` |
| Branch | `main` |
| Region | `Singapore` |
| Build Command | `bin/render-build.sh` |
| Start Command | `bin/rails server` |
| プラン | `Free` |

3. Render の環境変数（サーバー側だけに置く設定値）を設定する。値は GitHub に載せない

| 名前 | 値 |
|---|---|
| `DATABASE_URL` | Neon の接続先。`postgresql://` から始め、前後に `psql` や `'` を付けない |
| `RAILS_MASTER_KEY` | `config/master.key` の中身 |
| `USER_A_NAME` / `USER_A_EMAIL` / `USER_A_PASSWORD` | Aさんのアカウント |
| `USER_B_NAME` / `USER_B_EMAIL` / `USER_B_PASSWORD` | Bさんのアカウント |

4. **Deploy web service** を押す

### 2回目から

`main` に変更が入ると、Render が自動で公開し直します。
そのとき [bin/render-build.sh](bin/render-build.sh) が、データベースの更新と seed も実行します。記録は Neon にあるので消えません。

### 公開先のパスワードを変える

Render の **Environment** で `USER_A_PASSWORD` か `USER_B_PASSWORD` を変え、公開し直します。その人はログインし直しになります。

### 公開に失敗したとき

Render のログで、`aborted!` のすぐ下の行を見ます。
`bad URI` とある場合は、`DATABASE_URL` の形が間違っています。この行にはパスワードが表示されるので、人に見せないでください。

## 資料

- [要件定義](docs/requirements.md)
  - [ユースケース](docs/requirements/use-cases.md)
  - [機能要件](docs/requirements/functions.md)
  - [画面要件](docs/requirements/screens.md)
  - [データ項目と ER 図](docs/requirements/data.md)
  - [非機能要件](docs/requirements/non-functional.md)
- [技術選定](docs/tech-selection.md)
- [画面のモック](docs/mock/index.html)（ダウンロードしてブラウザで開くと操作できます）
- [開発ルール](CLAUDE.md)
