require "test_helper"

class ChartsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    # 月や年の境目で結果が変わらないように、今日を固定する
    travel_to Time.zone.local(2026, 12, 14, 12)
  end

  def create_record(date, product_type: "mix", size: "g250", quantity: 4, grams: nil)
    @user.production_records.create!(recorded_on: date, product_type:, size:, quantity:, grams:)
  end

  def ratio_rows
    css_select("#ratio-text li").map { |li| li.text.split.join(" ") }
  end

  test "未ログインでは開けない" do
    get charts_path

    assert_redirected_to new_session_path
  end

  test "初めは今月の推移と割合を表示する" do
    create_record "2026-12-11"
    create_record "2026-12-11", product_type: "lettuce", size: "g500", quantity: 1
    create_record "2026-12-12", product_type: "lettuce", size: "g500", quantity: 1
    sign_in_as(@user)
    get charts_path

    assert_response :success
    assert_select "select[name=period] option[selected]", "2026年12月"
    assert_select "select[name=ratio_month] option[selected]", "2026年12月"
    assert_select "#trend-chart"
    assert_select "#ratio-chart"
    assert_equal [ "ミックス 1,000g（50%）", "レタスのみ 1,000g（50%）" ], ratio_rows
    assert_select "nav a[aria-current=page]", "グラフ"
  end

  test "推移の期間と割合の月は、別々に選べる" do
    create_record "2025-12-31"
    create_record "2026-11-30", product_type: "lettuce"
    sign_in_as(@user)
    get charts_path(unit: "month", period: "2025-01-01", ratio_month: "2026-11-01")

    assert_select "select[name=period] option[selected]", "2025年"
    assert_select "select[name=ratio_month] option[selected]", "2026年11月"
    assert_select "#trend-chart"
    assert_equal [ "ミックス 0g（0%）", "レタスのみ 1,000g（100%）" ], ratio_rows
  end

  test "記録がない期間は、グラフの代わりに「記録がありません」と表示する" do
    create_record "2026-11-30"
    sign_in_as(@user)
    get charts_path

    assert_select "#trend-chart", 0
    assert_select "#ratio-chart", 0
    assert_select "section p", text: "記録がありません", count: 2
  end
end
