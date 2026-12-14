class ChartsController < ApplicationController
  include PeriodSelection

  # 種類の色。PRODUCT_TYPES の順（ミックス、レタスのみ）
  COLORS = [ "#2a78d6", "#eb6834" ].freeze

  def index
    @unit = params[:unit] == "month" ? "month" : "day"
    @periods, @period = select_period(params[:period], by: @unit)
    @trend = trend_series

    # 割合は、推移とは別に月を選ぶ
    @ratio_months, @ratio_month = select_period(params[:ratio_month], by: "day")
    month = ProductionRecord.where(recorded_on: @ratio_month.all_month).group(:product_type).sum(:grams)
    @ratio = ProductionRecord::PRODUCT_TYPES.map { |type, label| [ label, month.fetch(type, 0) ] }
  end

  private
    # 種類ごとの棒グラフのデータ。記録がない日（月）も 0 として並べる。記録が1件もなければ空
    def trend_series
      day = @unit == "day"
      totals = ProductionRecord.totals(day ? @period.all_month : @period.all_year, by: @unit)
      return [] if totals.empty?

      keys = day ? @period.all_month.to_a : (0..11).map { |i| @period.next_month(i) }
      ProductionRecord::PRODUCT_TYPES.keys.zip(COLORS).map do |type, color|
        label = ProductionRecord::PRODUCT_TYPES[type]
        data = keys.map { |key| [ day ? "#{key.day}日" : "#{key.month}月", totals.dig(key, type) || 0 ] }
        # 棒は枠線なしで塗りつぶす。上に重ねるレタスは、境目に白いすき間を入れる
        border = type == "lettuce" ? { bottom: 2 } : 0
        { name: label, data: data,
          dataset: { backgroundColor: color, borderColor: "#fff", borderWidth: border, borderRadius: 4, maxBarThickness: 24 } }
      end
    end
end
