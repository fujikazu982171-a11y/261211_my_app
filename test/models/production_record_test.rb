require "test_helper"

class ProductionRecordTest < ActiveSupport::TestCase
  def build(attributes = {})
    users(:one).production_records.new(
      { recorded_on: Date.current, product_type: "mix", size: "g250", quantity: 4 }.merge(attributes)
    )
  end

  test "規格×個数でグラム数を計算する" do
    { "g250" => 1000, "g500" => 2000, "sample" => 200 }.each do |size, grams|
      record = build(size: size)

      assert record.save, size
      assert_equal grams, record.grams, size
    end
  end

  test "送られたグラム数は使わず計算し直す" do
    record = build(grams: 1)
    record.save!

    assert_equal 1000, record.grams
  end

  test "端数は入力したグラム数を使い、個数は空にする" do
    record = build(size: "fraction", grams: 130)
    record.save!

    assert_equal 130, record.grams
    assert_nil record.quantity
  end

  test "個数は1〜999の整数だけ" do
    assert build(quantity: 1).valid?
    assert build(quantity: 999).valid?
    [ nil, "", 0, 1000, "1.5", "abc" ].each do |quantity|
      record = build(quantity: quantity)

      assert_not record.valid?, quantity.inspect
      assert_equal [ "個数は1〜999の整数で入力してください" ], record.errors.full_messages
    end
  end

  test "端数のグラム数は1〜99,999の整数だけ" do
    assert build(size: "fraction", grams: 1).valid?
    assert build(size: "fraction", grams: 99_999).valid?
    [ nil, 0, 100_000, "1.5" ].each do |grams|
      record = build(size: "fraction", grams: grams)

      assert_not record.valid?, grams.inspect
      assert_equal [ "グラム数は1〜99,999の整数で入力してください" ], record.errors.full_messages
    end
  end

  test "未来の日付は登録できない" do
    record = build(recorded_on: Date.current + 1)

    assert_not record.valid?
    assert_equal [ "未来の日付は登録できません" ], record.errors.full_messages
  end

  test "日付・種類・規格がないと登録できない" do
    record = build(recorded_on: nil, product_type: nil, size: nil, quantity: nil)

    assert_not record.valid?
    assert_equal [ "日付を選んでください", "種類を選んでください", "規格を選んでください" ], record.errors.full_messages
  end

  test "登録内容の文章を作る" do
    date = Date.new(2026, 12, 11)

    assert_equal "12/11 ミックス 250g × 4個（1,000g）", build(recorded_on: date).tap(&:valid?).summary
    assert_equal "12/11 レタスのみ 端数 130g",
      build(recorded_on: date, product_type: "lettuce", size: "fraction", grams: 130).tap(&:valid?).summary
  end
end
