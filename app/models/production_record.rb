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

  def fraction?
    size == "fraction"
  end

  # 個数を入力する規格（250g・500g・サンプル）かどうか
  def counted?
    SIZES.key?(size) && !fraction?
  end

  # 例：12/11 ミックス 250g × 4個（1,000g）
  def summary
    total = "#{ActiveSupport::NumberHelper.number_to_delimited(grams)}g"
    detail = fraction? ? "端数 #{total}" : "#{SIZES[size][:label]} × #{quantity}個（#{total}）"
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
