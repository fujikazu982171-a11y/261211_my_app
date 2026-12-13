require "test_helper"

class SeedsTest < ActiveSupport::TestCase
  test "アカウントを作り、何回実行しても増えない" do
    assert_difference "User.count", 1 do
      2.times { seed_with("USER_A_NAME" => "Aさん", "USER_A_EMAIL" => "new@example.com", "USER_A_PASSWORD" => "first-pass") }
    end
    assert User.authenticate_by(email_address: "new@example.com", password: "first-pass")
  end

  test "パスワードを変えると上書きし、ログイン状態を消す" do
    user = users(:one)
    user.sessions.create!

    seed_with("USER_A_NAME" => user.name, "USER_A_EMAIL" => user.email_address, "USER_A_PASSWORD" => "changed-pass")

    assert user.reload.authenticate("changed-pass")
    assert_empty user.sessions
  end

  test "パスワードが同じならログイン状態を残す" do
    user = users(:one)
    user.sessions.create!

    seed_with("USER_A_NAME" => user.name, "USER_A_EMAIL" => user.email_address, "USER_A_PASSWORD" => "password")

    assert_equal 1, user.sessions.count
  end

  test "環境変数がなければ何もしない" do
    assert_no_difference("User.count") { seed_with({}) }
  end

  test "一部しか設定されていなければエラー" do
    assert_raises(RuntimeError) { seed_with("USER_A_EMAIL" => "new@example.com") }
  end

  private
    # 環境変数を一時的に入れ替えて seed を実行する
    def seed_with(values)
      keys = %w[A B].product(%w[NAME EMAIL PASSWORD]).map { |key, item| "USER_#{key}_#{item}" }
      original = ENV.to_h.slice(*keys)
      keys.each { |key| ENV[key] = values[key] }
      load Rails.root.join("db/seeds.rb")
    ensure
      keys.each { |key| ENV[key] = original[key] }
    end
end
