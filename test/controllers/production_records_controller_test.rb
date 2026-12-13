require "test_helper"

class ProductionRecordsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:one) }

  def record_params(attributes = {})
    { production_record: { recorded_on: Date.current, product_type: "mix", size: "g250", quantity: "4" }.merge(attributes) }
  end

  test "未ログインでは登録できない" do
    assert_no_difference "ProductionRecord.count" do
      post production_records_path, params: record_params
    end

    assert_redirected_to new_session_path
  end

  test "ログイン後のトップは登録画面で、日付は今日、種類と規格は未選択" do
    sign_in_as(@user)
    get root_path

    assert_response :success
    assert_select "h1", "登録"
    assert_select "input[type=date][value=?]", Date.current.to_s
    assert_select "[data-record-form-target=dateText]", Date.current.strftime("%Y/%m/%d")
    assert_select "input[type=radio]", 6
    assert_select "input[type=radio][checked]", 0
  end

  test "登録すると、登録した内容を表示する" do
    sign_in_as(@user)

    assert_difference "ProductionRecord.count", 1 do
      post production_records_path, params: record_params
    end

    assert_redirected_to root_path
    follow_redirect!
    assert_select "#notice", /ミックス 250g × 4個（1,000g）を登録しました/
  end

  test "登録した人は、送られた値ではなくログインしている人になる" do
    sign_in_as(@user)
    post production_records_path, params: record_params(user_id: users(:two).id)

    assert_equal @user, ProductionRecord.last.user
  end

  test "誤りがあると登録せず、入力した内容を残す" do
    sign_in_as(@user)

    assert_no_difference "ProductionRecord.count" do
      post production_records_path, params: record_params(quantity: "1.5")
    end

    assert_response :unprocessable_entity
    assert_select "#errors li", "個数は1〜999の整数で入力してください"
    assert_select "input[value=mix][checked]"
    assert_select "input[value=g250][checked]"
    assert_select "#production_record_quantity[value=?]", "1.5"
  end
end
