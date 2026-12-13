# 生産量管理アプリ

水耕栽培レタスの出荷量を記録し、表・グラフ・合計グラム数で確認するアプリです。
iPhone で入力しやすい画面にします。スクール初級編の最終課題として作っています。

現在はログイン、生産量の登録、一覧（絞り込み）まで作った段階です。編集・削除・合計・グラフは、これから実装します。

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
