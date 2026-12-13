# 利用者のアカウントを、環境変数の内容で作る（登録画面は作らないため）。
# 何回実行しても同じ結果になる。パスワードを変えて実行すると上書きする（F-11）。
%w[A B].each do |key|
  values = %w[NAME EMAIL PASSWORD].map { |item| ENV["USER_#{key}_#{item}"].presence }

  # 3つとも空なら何もしない（bin/setup などを失敗させないため）
  next if values.none?
  raise "USER_#{key}_NAME / EMAIL / PASSWORD は3つとも設定してください" unless values.all?

  name, email_address, password = values
  user = User.find_or_initialize_by(email_address: email_address)
  password_changed = user.persisted? && !user.authenticate(password)

  user.name = name
  user.password = password if user.new_record? || password_changed

  User.transaction do
    user.save!
    # パスワードが変わった利用者は、ログインし直してもらう
    user.sessions.destroy_all if password_changed
  end
end
