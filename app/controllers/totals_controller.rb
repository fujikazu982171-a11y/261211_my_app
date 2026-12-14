class TotalsController < ApplicationController
  def index
    @unit = params[:unit] == "month" ? "month" : "day"
    # 日別は「月」を、月別は「年」を選ぶ。どちらも、その初日の日付で表す
    start_of_period = @unit == "day" ? :beginning_of_month : :beginning_of_year
    current = Date.current.public_send(start_of_period)

    # 選べるのは、記録がある期間と、今の期間
    recorded = ProductionRecord.distinct.pluck(:recorded_on).map(&start_of_period)
    @periods = (recorded | [ current ]).sort.reverse

    # 選択肢にない値は、今の期間にする
    @period = @periods.find { |period| period.iso8601 == params[:period] } || current
    range = @unit == "day" ? @period.all_month : @period.all_year
    @totals = ProductionRecord.totals(range, by: @unit)
  end
end
