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
    assert_select "[data-date-field-target=text]", Date.current.strftime("%Y/%m/%d")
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

  def create_record(attributes = {})
    @user.production_records.create!(record_params(attributes)[:production_record])
  end

  # 一覧に表示された記録の id を、上から順に返す
  def listed_ids
    css_select("turbo-frame#records li[id^=production_record_]").map { |li| li["id"].delete_prefix("production_record_").to_i }
  end

  test "未ログインでは一覧を開けない" do
    get production_records_path

    assert_redirected_to new_session_path
  end

  test "一覧は新しい日付順で、同じ日は後で登録したものが上" do
    old = create_record(recorded_on: Date.current - 2)
    first = create_record
    second = create_record(size: "fraction", quantity: nil, grams: "130")
    sign_in_as(users(:two))
    get production_records_path

    assert_response :success
    assert_equal [ second.id, first.id, old.id ], listed_ids
    assert_select "#production_record_#{first.id}", /ミックス.*250g × 4.*1,000g.*Aさん/m
    assert_select "#production_record_#{second.id}", /端数.*130g/m
    assert_select "nav a[aria-current=page]", "一覧"
  end

  test "種類・規格・期間で絞り込め、組み合わせられる" do
    mix = create_record(recorded_on: Date.current - 10)
    lettuce = create_record(recorded_on: Date.current - 5, product_type: "lettuce")
    large = create_record(size: "g500")
    sign_in_as(@user)

    {
      { product_type: "lettuce" } => [ lettuce ],
      { size: "g500" } => [ large ],
      { from: Date.current - 5 } => [ large, lettuce ],
      { to: Date.current - 5 } => [ lettuce, mix ],
      { from: Date.current - 10, to: Date.current - 1, product_type: "mix", size: "g250" } => [ mix ]
    }.each do |conditions, expected|
      get production_records_path, params: conditions

      assert_equal expected.map(&:id), listed_ids, conditions.inspect
    end
  end

  test "選んだ条件を入力欄に残す" do
    sign_in_as(@user)
    get production_records_path, params: { product_type: "mix", size: "g500", from: "2026-12-01" }

    assert_select "select[name=product_type] option[selected][value=mix]"
    assert_select "select[name=size] option[selected][value=g500]"
    assert_select "input[name=from][value=?]", "2026-12-01"
    assert_select "[data-date-field-target=text]", "2026/12/01"
  end

  test "選択肢にない値や壊れた日付は、条件にしない" do
    record = create_record
    sign_in_as(@user)

    [
      { product_type: "x", size: "x", from: "abc", to: "2026-02-30" },
      { product_type: [ "mix" ], from: { a: "1" } }
    ].each do |conditions|
      get production_records_path, params: conditions

      assert_response :success
      assert_equal [ record.id ], listed_ids, conditions.inspect
    end
  end

  test "条件に合う記録がないことを表示する" do
    sign_in_as(@user)
    get production_records_path

    assert_select "turbo-frame#records", /記録がありません/
  end

  test "新しい50件まで表示し、超えたら全件数を表示する" do
    records = Array.new(50) { create_record }
    sign_in_as(@user)
    get production_records_path

    assert_select "#limit-note", 0

    oldest = create_record(recorded_on: Date.current - 1)
    get production_records_path

    assert_equal records.map(&:id).reverse, listed_ids
    assert_not_includes listed_ids, oldest.id
    assert_select "#limit-note", "新しい50件を表示中（全51件）"
  end

  test "未ログインでは編集・保存・削除できない" do
    record = create_record

    get edit_production_record_path(record)
    assert_redirected_to new_session_path

    patch production_record_path(record), params: record_params(quantity: "9")
    assert_redirected_to new_session_path
    assert_equal 4, record.reload.quantity

    assert_no_difference "ProductionRecord.count" do
      delete production_record_path(record)
    end
    assert_redirected_to new_session_path
  end

  test "一覧の行は編集画面へのリンクになっている" do
    record = create_record
    sign_in_as(@user)
    get production_records_path

    assert_select "#production_record_#{record.id} a[href=?][data-turbo-frame=_top]", edit_production_record_path(record)
  end

  test "編集画面には今の内容が入っている" do
    record = create_record(recorded_on: Date.current - 1, product_type: "lettuce", size: "fraction", quantity: nil, grams: "130")
    sign_in_as(@user)
    get edit_production_record_path(record)

    assert_response :success
    assert_select "h1", "編集"
    assert_select "input[type=date][value=?]", (Date.current - 1).to_s
    assert_select "input[value=lettuce][checked]"
    assert_select "input[value=fraction][checked]"
    assert_select "#production_record_grams[value=?]", "130"
    assert_select "input[type=submit][value=?]", "保存する"
    assert_select "dialog form[action=?] input[name=_method][value=delete]", production_record_path(record)
    assert_select "nav a[aria-current=page]", "一覧"
  end

  test "保存するとグラム数を計算し直し、登録した人は変わらない" do
    record = create_record
    sign_in_as(users(:two))
    patch production_record_path(record), params: record_params(size: "g500", quantity: "3", user_id: users(:two).id)

    assert_redirected_to production_records_path
    assert_equal [ 3, 1500, @user ], record.reload.values_at(:quantity, :grams).push(record.user)
    follow_redirect!
    assert_select "#notice", /ミックス 500g × 3個（1,500g）に保存しました/
  end

  test "誤りがあると保存せず、入力した内容を残す" do
    record = create_record
    sign_in_as(@user)
    patch production_record_path(record), params: record_params(quantity: "0")

    assert_response :unprocessable_entity
    assert_select "h1", "編集"
    assert_select "#errors li", "個数は1〜999の整数で入力してください"
    assert_select "#production_record_quantity[value=?]", "0"
    assert_equal 4, record.reload.quantity
  end

  test "削除すると一覧から消える" do
    record = create_record
    sign_in_as(users(:two))

    assert_difference "ProductionRecord.count", -1 do
      delete production_record_path(record)
    end

    assert_redirected_to production_records_path
    follow_redirect!
    assert_select "#notice", "削除しました"
    assert_empty listed_ids
  end

  test "今年でない記録は、年も表示する" do
    record = create_record(recorded_on: Date.new(Date.current.year - 1, 12, 11))
    sign_in_as(@user)
    get production_records_path

    assert_select "#production_record_#{record.id}", /#{Date.current.year - 1}\/12\/11/
  end
end
