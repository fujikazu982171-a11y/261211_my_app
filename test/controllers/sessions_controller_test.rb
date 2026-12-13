require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = User.take }

  test "new" do
    get new_session_path
    assert_response :success
  end

  test "create with valid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "password" }

    assert_redirected_to root_path
    assert cookies[:session_id]
  end

  test "create with invalid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "wrong" }

    assert_redirected_to new_session_path
    assert_nil cookies[:session_id]
  end

  test "destroy" do
    sign_in_as(User.take)

    delete session_path

    assert_redirected_to new_session_path
    assert_empty cookies[:session_id]
  end

  test "未ログインではトップ画面を開けない" do
    get root_path

    assert_redirected_to new_session_path
  end

  test "ログイン後は開こうとした画面に戻る" do
    get root_url(from: "bookmark")
    post session_path, params: { email_address: @user.email_address, password: "password" }

    assert_redirected_to root_url(from: "bookmark")
  end

  test "間違えるとどちらが違うか分からないメッセージを出す" do
    post session_path, params: { email_address: "nobody@example.com", password: "password" }

    assert_equal "メールアドレスかパスワードが違います", flash[:alert]
  end

  test "ログアウト後はトップ画面を開けない" do
    sign_in_as(@user)
    delete session_path

    get root_path

    assert_redirected_to new_session_path
  end
end
