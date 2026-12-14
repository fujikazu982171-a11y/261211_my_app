# 合計とグラフの画面で使う、期間（月または年）の選び方
module PeriodSelection
  private
    # 期間は、その初日の日付で表す。by は "day"（月を選ぶ）か "month"（年を選ぶ）
    # 返すのは [ 選べる期間（新しい順）, 選ばれた期間 ]
    def select_period(value, by:)
      start_of_period = by == "day" ? :beginning_of_month : :beginning_of_year
      current = Date.current.public_send(start_of_period)

      # 選べるのは、記録がある期間と、今の期間
      recorded = ProductionRecord.distinct.pluck(:recorded_on).map(&start_of_period)
      periods = (recorded | [ current ]).sort.reverse

      # 選択肢にない値は、今の期間にする
      [ periods, periods.find { |period| period.iso8601 == value } || current ]
    end
end
