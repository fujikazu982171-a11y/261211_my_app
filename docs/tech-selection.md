# 技術選定

元の資料：[要件定義](requirements.md) ／ [非機能要件](requirements/non-functional.md)

技術選定とは、「アプリを何で作り、どこで動かすか」を決めることです。
バージョンや料金は2026年12月13日に確認した内容です（3 の表の実際に使っているバージョンは、12月14日に確認しました）。変わることがあるので、使う前にもう一度確認します。

## 1. 用語

| 用語 | 意味 |
|---|---|
| フレームワーク | アプリを作るための土台。よく使う機能が初めから用意されている |
| ライブラリ（gem） | 部品として使う外部のプログラム。Ruby では gem（ジェム）と呼ぶ |
| デプロイ（公開） | 作ったアプリをサーバーに置いて、使える状態にすること |
| WSL | Windows の中で Linux を動かす仕組み |

## 2. 全体像

```mermaid
flowchart LR
  subgraph dev[開発：自分の PC]
    W[WSL の Ubuntu]
  end
  W -->|push| G[GitHub]
  subgraph phase1[開発中・課題提出時]
    R[Render：アプリ] --> N[Neon：PostgreSQL]
  end
  subgraph phase2[実際に使う段階]
    RA[Railway：アプリ] --> RD[Railway：PostgreSQL]
  end
  G --> R
  G --> RA
```

## 3. 決定した内容

| 項目 | 内容 | 理由 |
|---|---|---|
| 言語 | Ruby 4.0 系（4.0.10） | 現在の安定版。Rails 8.1 が必要とするのは 3.2 以上 |
| フレームワーク | Rails 8.1（8.1.4.1 以上。使っているのは 8.1.4.1） | 要件の Rails 8 の最新版。8.1.4.1 は安全性の修正版 |
| 画面 | Rails の画面 + Hotwire（画面の一部だけを更新する仕組み。Turbo 8.0.23、Stimulus 3.2.2）+ importmap（JavaScript を読み込む仕組み。importmap-rails 2.2.3） | Rails の標準。JavaScript を組み立てる別の作業が要らない |
| 見た目 | Tailwind CSS 4.3.5（tailwindcss-rails 4.7.0） | iPhone と PC の両方に合わせた画面を作りやすい |
| グラフ | Chartkick 5.3.1 + Chart.js 4.6.2 | 少ないコードでグラフが作れる。集計は合計の画面と同じ処理を使う（日付だけを保存していて時刻の区切りを考えなくてよいため、groupdate は入れない） |
| データベース | PostgreSQL（開発環境は 18.7） | Neon と Railway のどちらでも同じ種類を使える |
| ログイン | Rails 標準の認証ジェネレーター（Rails 8.1.4.1、bcrypt 3.1.22） | 要件で決定済み。メール再設定の部分は削除する |
| 日本語の表示 | rails-i18n 8.1.2 | Rails が出すエラーや日付の表示を日本語にできる |
| テスト | Minitest 6.1.0 | Rails の標準で、追加の部品が要らない |
| 開発環境 | WSL の Ubuntu 26.04 | 公開先と同じ Linux で開発できる |

### 使わない機能

アプリを作る命令（`rails new`）で、次の機能は省きます。このアプリには必要ないためです。

- Solid Queue / Solid Cache / Solid Cable（後で実行する処理、一時保存、リアルタイム通信）
- Kamal（自分のサーバーへ公開する道具）
- 画像やファイルの保存

## 4. 開発環境

- WSL の Ubuntu に Ruby と PostgreSQL を入れる
- プロジェクトは Ubuntu 側のフォルダに取り直し（GitHub から clone）、Cursor から WSL に接続して開く
  - Windows 側のフォルダのまま使うと動作が遅く、日本語や空白を含む場所は部品のインストールで失敗することがある
- 導入の作業は、実装の最初の Issue で行う

## 5. 公開先とデータベース

| 時期 | アプリ | データベース | 費用 |
|---|---|---|---|
| 開発中・課題提出時 | Render（無料） | Neon（無料） | 0円 |
| 実際に使う段階 | Railway（Hobby） | Railway の PostgreSQL | 月5ドルから |

- 地域は Render と Neon の両方で Singapore を選ぶ（どちらも東京がない）
- Render には Ruby の標準の実行環境で公開する。無料プランでは公開前の命令が使えないため、ビルド用のスクリプト（公開時に自動で実行する手順書）で、データベースの更新と seed を実行する
- Render のページには Ruby 4.0 の記載がないが、2026年12月14日の最初の公開で、4.0.10 が動くことを確認した

### データの移行
- 時期：Bさんが実際に使い始める直前
- 方法：Neon からデータを書き出し（pg_dump）、Railway のデータベースに読み込む
- 移行後は、月1回のバックアップを設定する

## 6. パスワードの再設定

1. Aさんが、公開先の画面で、パスワードの環境変数（サーバー側だけに置く設定値）を新しい値に変える
2. 再デプロイすると、seed がパスワードを新しい値で上書きする
3. パスワードが変わった利用者のログイン状態は消し、ログインし直してもらう

Render の無料プランはサーバーで命令を打てないため、この方法にします。Railway でも同じ手順が使えます。

## 7. 比べた候補

| 項目 | 候補 | 選ばなかった理由 |
|---|---|---|
| データベース | Render の無料 PostgreSQL | 作成から30日で期限が切れ、控えも取れない |
| データベース | SQLite（ファイルに保存する方式） | Render の無料プランは、停止するとサーバー内のファイルが消える |
| 開発環境 | Docker | 学ぶことが増える |
| 開発環境 | Windows に直接入れる | 部品のインストールで失敗しやすく、公開先と環境が違う |

## 8. 注意点

- Rails 8.1 は不具合の修正の期間が2026年10月10日に終わり、安全性の修正は2027年10月10日まで。新しい版が出たら更新を検討する
- 開発中・提出時は、Render が15分、Neon が5分使わないと停止する。久しぶりに開くと時間がかかる
- Railway は使った分の料金がかかり、月5ドルを超える可能性がある。移行後に管理画面で確認する

## 9. 公式の情報

- [Ruby のダウンロード](https://www.ruby-lang.org/en/downloads/)
- [Rails のサポート期間](https://rubyonrails.org/maintenance)
- [Render：Rails 8 の公開手順](https://render.com/docs/deploy-rails-8)
- [Render：無料プランの制限](https://render.com/docs/free)
- [Neon：料金プラン](https://neon.com/docs/introduction/plans)
- [Railway：料金プラン](https://docs.railway.com/pricing/plans)
- [Chartkick](https://chartkick.com/)
