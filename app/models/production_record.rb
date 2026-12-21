class ProductionRecord < ApplicationRecord
  # 保存する値 => 画面の表示
  PRODUCT_TYPES = { "mix" => "ミックス", "lettuce" => "レタスのみ" }.freeze

  # grams は 1個のグラム数。端数はグラム数を直接入力するので nil
  SIZES = {
    "g250" => { label: "250g", grams: 250 },
    "g500" => { label: "500g", grams: 500 },
    "sample" => { label: "サンプル", option: "サンプル（50g）", grams: 50 },
    "fraction" => { label: "端数", grams: nil }
  }.freeze

  MAX_QUANTITY = 999
  MAX_GRAMS = 99_999

  belongs_to :user

  before_validation :calculate_grams

  validates :recorded_on, presence: { message: "を選んでください" }
  validates :product_type, inclusion: { in: PRODUCT_TYPES.keys, message: "を選んでください" }
  validates :size, inclusion: { in: SIZES.keys, message: "を選んでください" }
  validates :quantity,
    numericality: { only_integer: true, in: 1..MAX_QUANTITY, message: "は1〜999の整数で入力してください" },
    if: :counted?
  validates :grams,
    numericality: { only_integer: true, in: 1..MAX_GRAMS, message: "は1〜99,999の整数で入力してください" },
    if: :fraction?
  validate :recorded_on_must_not_be_future

  # 新しい日付順。同じ日は、後で登録したものを上にする
  scope :newest_first, -> { order(recorded_on: :desc, id: :desc) }

  # 一覧の絞り込み。空や、選択肢にない値は、条件にしない
  def self.filtered(product_type: nil, size: nil, from: nil, to: nil)
    records = all
    records = records.where(product_type: product_type) if PRODUCT_TYPES.key?(product_type)
    records = records.where(size: size) if SIZES.key?(size)
    records = records.where(recorded_on: from..to) if from || to
    records
  end

  # 期間内のグラム数を、日（または月）ごと・種類ごとに足して、新しい順に返す
  # 例：{ 12月11日 => { "mix" => 1000, "lettuce" => 500 } }
  def self.totals(range, by:)
    # 足し算はデータベースに任せる（1日・1種類につき1行になる）
    daily = where(recorded_on: range).group(:recorded_on, :product_type).sum(:grams)

    rows = daily.each_with_object({}) do |((date, product_type), grams), result|
      key = by == "month" ? date.beginning_of_month : date
      # Hash.new(0) は、記録がない種類を 0 にする
      (result[key] ||= Hash.new(0))[product_type] += grams
    end

    rows.sort.reverse.to_h
  end

  # 画面から送られた「2026-12-14」の形の文字を日付にする。壊れた値は nil
  def self.parse_date(value)
    Date.iso8601(value) if value.to_s.match?(/\A\d{4}-\d{2}-\d{2}\z/)
  rescue Date::Error
    nil
  end

  def fraction?
    size == "fraction"
  end

  # 個数を入力する規格（250g・500g・サンプル）かどうか
  def counted?
    SIZES.key?(size) && !fraction?
  end

  # 例：250g × 4個（1,000g）
  def detail
    total = "#{ActiveSupport::NumberHelper.number_to_delimited(grams)}g"
    fraction? ? "端数 #{total}" : "#{SIZES[size][:label]} × #{quantity}個（#{total}）"
  end

  # 例：12/11 ミックス 250g × 4個（1,000g）
  def summary
    "#{recorded_on.month}/#{recorded_on.day} #{PRODUCT_TYPES[product_type]} #{detail}"
  end

  private
    # 画面から送られた値は書き換えられるので、グラム数は必ずここで計算し直す
    def calculate_grams
      if fraction?
        self.quantity = nil
      elsif counted?
        self.grams = quantity && SIZES[size][:grams] * quantity
      end
    end

    def recorded_on_must_not_be_future
      errors.add(:base, "未来の日付は登録できません") if recorded_on && recorded_on > Date.current
    end
end
