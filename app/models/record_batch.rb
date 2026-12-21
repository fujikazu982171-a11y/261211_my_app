# 登録画面で、複数の規格（250g・500g…）を 1回でまとめて登録するための入力のまとまり。
# 日付と種類は共通で、規格ごとに個数（端数はグラム数）を入れる。空か 0 の規格は登録しない。
# どれか 1つでも誤りがあるときは、何も登録しない。
class RecordBatch
  include ActiveModel::Model

  attr_reader :user, :recorded_on, :product_type

  # entries は { "g250" => "2", "g500" => "1", "fraction" => "130" } の形
  def initialize(user:, recorded_on: nil, product_type: nil, entries: {})
    @user = user
    @recorded_on = recorded_on.is_a?(String) ? ProductionRecord.parse_date(recorded_on) : recorded_on
    @product_type = product_type
    # 規格にない名前は捨てる
    @entries = entries.to_h.slice(*ProductionRecord::SIZES.keys).transform_values { |value| value.to_s.strip }
  end

  # 画面の入力欄に戻す文字（誤りがあったときも、入力した文字のまま戻す）
  def entry(size)
    @entries[size]
  end

  # 入力があった規格の分だけ、登録する記録を作る（まだ保存しない）
  def records
    @records ||= ProductionRecord::SIZES.keys.filter_map do |size|
      next unless filled?(size)

      amount = size == "fraction" ? { grams: entry(size) } : { quantity: entry(size) }
      ProductionRecord.new(user: user, recorded_on: recorded_on, product_type: product_type, size: size, **amount)
    end
  end

  # 全部正しいときだけ、まとめて保存する。保存できたら true
  def save
    errors.clear
    errors.add(:base, "規格を1つ以上入力してください") if records.empty?
    error_messages.each { |message| errors.add(:base, message) }
    return false if errors.any?

    # 途中で失敗しても、一部だけ登録されないようにする
    ProductionRecord.transaction { records.each(&:save!) }
    true
  end

  # 例：12/11 ミックス 250g × 1個（250g）、500g × 1個（500g）
  def summary
    first = records.first
    "#{first.recorded_on.month}/#{first.recorded_on.day} #{ProductionRecord::PRODUCT_TYPES[first.product_type]} " \
      "#{records.map(&:detail).join("、")}"
  end

  private
    # 空と 0 は「登録しない」。0.5 や abc は、誤りとして知らせたいので登録対象に残す
    def filled?(size)
      entry(size).present? && !entry(size).match?(/\A0+\z/)
    end

    # 日付や種類の誤りは、規格ごとに同じ文が並ばないよう 1回だけ出す
    def error_messages
      records.flat_map do |record|
        record.valid?
        record.errors.map do |error|
          measured = %i[quantity grams].include?(error.attribute)
          measured ? "#{ProductionRecord::SIZES[record.size][:label]}の#{error.full_message}" : error.full_message
        end
      end.uniq
    end
end
