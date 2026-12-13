module ProductionRecordsHelper
  # 今年の記録は「12/11」、それ以外の年は取り違えないように「2025/12/11」
  def list_date(date)
    date.year == Date.current.year ? "#{date.month}/#{date.day}" : date.strftime("%Y/%m/%d")
  end
end
