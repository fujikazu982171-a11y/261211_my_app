require "test_helper"

class TotalsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    # 月や年の境目で結果が変わらないように、今日を固定する
    travel_to Time.zone.local(2026, 12, 14, 12)
  end

  def create_record(date, product_type: "mix", size: "g250", quantity: 4, grams: nil)
    @user.production_records.create!(recorded_on: date, product_type:, size:, quantity:, grams:)
  end

  # 表の中身を、行ごとの文字の配列にする
  def rows
    css_select("tbody tr").map { |tr| tr.css("th, td").map { |cell| cell.text.strip } }
  end

  test "未ログインでは開けない" do
    get totals_path

    assert_redirected_to new_session_path
  end

  test "初めは今月の日別で、同じ日の記録を種類別と全体で足して新しい順に表示する" do
    create_record "2026-12-10", product_type: "lettuce", size: "fraction", quantity: nil, grams: 130
    create_record "2026-12-11"
    create_record "2026-12-11", quantity: 1
    create_record "2026-12-11", product_type: "lettuce", size: "g500", quantity: 1
    create_record "2026-11-30"
    sign_in_as(@user)
    get totals_path

    assert_response :success
    assert_equal [ [ "12/11", "1,250", "500", "1,750" ], [ "12/10", "0", "130", "130" ] ], rows
    assert_select "select[name=period] option[selected]", "2026年12月"
    assert_select "nav a[aria-current=page]", "合計"
  end

  test "日別は月を選べる" do
    create_record "2026-11-30"
    create_record "2026-12-01"
    sign_in_as(@user)
    get totals_path(period: "2026-11-01")

    assert_equal [ [ "11/30", "1,000", "0", "1,000" ] ], rows
    assert_select "select[name=period] option", 2
  end

  test "月別は今年の記録を月ごとに足し、年を選べる" do
    create_record "2025-12-31"
    create_record "2026-01-01"
    create_record "2026-01-31"
    create_record "2026-12-01", product_type: "lettuce"
    sign_in_as(@user)
    get totals_path(unit: "month")

    assert_equal [ [ "12月", "0", "1,000", "1,000" ], [ "1月", "2,000", "0", "2,000" ] ], rows

    get totals_path(unit: "month", period: "2025-01-01")

    assert_equal [ [ "12月", "1,000", "0", "1,000" ] ], rows
  end

  test "編集や削除をすると、合計も変わる" do
    record = create_record "2026-12-11"
    sign_in_as(@user)

    record.update!(quantity: 2)
    get totals_path
    assert_equal [ [ "12/11", "500", "0", "500" ] ], rows

    record.destroy!
    get totals_path
    assert_equal [ [ "記録がありません" ] ], rows
  end

  test "選択肢にない値は、今の期間の日別にする" do
    create_record "2026-12-11"
    sign_in_as(@user)

    [ { unit: "x", period: "abc" }, { unit: [ "month" ], period: [ "2026-11-01" ] } ].each do |conditions|
      get totals_path, params: conditions

      assert_response :success
      assert_equal [ [ "12/11", "1,000", "0", "1,000" ] ], rows, conditions.inspect
    end
  end
end
