require "test_helper"

class RecordBatchTest < ActiveSupport::TestCase
  def build(attributes = {})
    RecordBatch.new(
      **{ user: users(:one), recorded_on: Date.current, product_type: "mix", entries: { "g250" => "1", "g500" => "1" } }.merge(attributes)
    )
  end

  test "入力のあった規格の分だけ、決まった順に記録を作る" do
    batch = build(entries: { "fraction" => "130", "g500" => "2", "g250" => "", "sample" => "0" })

    assert_equal %w[g500 fraction], batch.records.map(&:size)
  end

  test "まとめて保存する" do
    batch = build

    assert_difference "ProductionRecord.count", 2 do
      assert batch.save
    end
    assert_equal [ 250, 500 ], batch.records.map(&:grams)
  end

  test "規格にない名前の入力は捨てる" do
    batch = build(entries: { "g250" => "1", "g999" => "5", "user_id" => "1" })

    assert_equal %w[g250], batch.records.map(&:size)
  end

  test "1つも入力がなければ保存しない" do
    [ {}, { "g250" => "" }, { "g250" => "0", "g500" => "00" } ].each do |entries|
      batch = build(entries: entries)

      assert_no_difference("ProductionRecord.count") { assert_not batch.save, entries.inspect }
      assert_equal [ "規格を1つ以上入力してください" ], batch.errors.full_messages
    end
  end

  test "1つでも誤りがあれば、どれも保存しない" do
    batch = build(entries: { "g250" => "3", "g500" => "1000", "fraction" => "abc" })

    assert_no_difference("ProductionRecord.count") { assert_not batch.save }
    assert_equal [ "500gの個数は1〜999の整数で入力してください", "端数のグラム数は1〜99,999の整数で入力してください" ], batch.errors.full_messages
  end

  test "日付や種類の誤りは、規格が複数あっても 1回だけ知らせる" do
    batch = build(recorded_on: "", product_type: nil)

    assert_not batch.save
    assert_equal [ "日付を選んでください", "種類を選んでください" ], batch.errors.full_messages
  end

  test "日付の文字は日付にする。壊れた日付は未入力と同じ" do
    assert_equal Date.new(2026, 12, 11), build(recorded_on: "2026-12-11").recorded_on
    assert_nil build(recorded_on: "2026-02-30").recorded_on
  end

  test "未来の日付は保存しない" do
    batch = build(recorded_on: Date.current + 1)

    assert_no_difference("ProductionRecord.count") { assert_not batch.save }
    assert_equal [ "未来の日付は登録できません" ], batch.errors.full_messages
  end

  test "途中で保存に失敗したら、先に保存した分も取り消す" do
    batch = build
    batch.records.last.define_singleton_method(:save!) { raise ActiveRecord::RecordInvalid, self }

    assert_no_difference("ProductionRecord.count") do
      assert_raises(ActiveRecord::RecordInvalid) { batch.save }
    end
  end

  test "入力した文字は、誤りがあってもそのまま画面に戻せる" do
    batch = build(entries: { "g250" => " 1.5 " })

    assert_equal "1.5", batch.entry("g250")
    assert_nil batch.entry("g500")
  end

  test "登録内容の文は、日付・種類・規格ごとの内容をまとめる（グラム数は保存のときに計算されるので、保存したあとで使う）" do
    batch = build(recorded_on: Date.new(2026, 12, 11), entries: { "g250" => "1", "g500" => "2", "fraction" => "130" })
    batch.save

    assert_equal "12/11 ミックス 250g × 1個（250g）、500g × 2個（1,000g）、端数 130g", batch.summary
  end
end
