#!/usr/bin/env bash
# Render で公開するたびに、自動で実行する手順

# 途中で失敗したら、そこで止める（壊れた状態で公開しないため）
set -o errexit

# 部品を入れる
bundle install

# 画面用のファイル（CSS や JavaScript）を準備する
bin/rails assets:precompile
bin/rails assets:clean

# データベースの表を最新にする
bin/rails db:migrate

# アカウントを作る。環境変数のパスワードが変わっていれば上書きする
bin/rails db:seed
