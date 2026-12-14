class TotalsController < ApplicationController
  include PeriodSelection

  def index
    @unit = params[:unit] == "month" ? "month" : "day"
    @periods, @period = select_period(params[:period], by: @unit)
    range = @unit == "day" ? @period.all_month : @period.all_year
    @totals = ProductionRecord.totals(range, by: @unit)
  end
end
