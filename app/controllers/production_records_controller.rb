class ProductionRecordsController < ApplicationController
  LIST_LIMIT = 50
  # 登録した日付を覚えておく時間
  DATE_KEEP_TIME = 30.minutes

  def index
    @filter = {
      product_type: params[:product_type],
      size: params[:size],
      from: ProductionRecord.parse_date(params[:from]),
      to: ProductionRecord.parse_date(params[:to])
    }
    records = ProductionRecord.filtered(**@filter)
    @total = records.count
    @records = records.newest_first.includes(:user).limit(LIST_LIMIT)
  end

  def new
    @batch = RecordBatch.new(user: Current.user, recorded_on: remembered_date || Date.current)
  end

  def create
    # 登録した人は入力させず、ログインしている人にする
    @batch = RecordBatch.new(user: Current.user, **batch_params)

    if @batch.save
      remember_date(@batch.recorded_on)
      redirect_to root_path, notice: "#{@batch.summary}を登録しました", status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  end

  # 記録は 2人とも編集・削除できるので、自分の記録には絞らない
  def edit
    @record = ProductionRecord.find(params[:id])
  end

  def update
    @record = ProductionRecord.find(params[:id])

    if @record.update(record_params)
      redirect_to production_records_path, notice: "#{@record.summary}に保存しました", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    ProductionRecord.find(params[:id]).destroy!
    redirect_to production_records_path, notice: "削除しました", status: :see_other
  end

  private
    # 日付を変えて登録したあと、次の登録でも同じ日付を使う。登録の操作が止まって
    # この時間がたつと今日に戻す（何度も同じ日付で登録する作業を楽にするため）
    def remembered_date
      registered_at = session[:recorded_on_at]
      return unless registered_at && Time.current.to_i - registered_at <= DATE_KEEP_TIME.to_i

      date = ProductionRecord.parse_date(session[:recorded_on])
      date if date && date <= Date.current
    end

    # 今日の日付は覚えない（覚えると、日をまたいだときに昨日のままになる）
    def remember_date(date)
      if date == Date.current
        session.delete(:recorded_on)
        session.delete(:recorded_on_at)
      else
        session[:recorded_on] = date.iso8601
        session[:recorded_on_at] = Time.current.to_i
      end
    end

    # entries は規格の名前が増えても通るように、中身を決め打ちしない（使う規格は RecordBatch が選ぶ）
    def batch_params
      params.expect(record_batch: [ :recorded_on, :product_type, entries: {} ]).to_h.symbolize_keys
    end

    def record_params
      params.expect(production_record: %i[recorded_on product_type size quantity grams])
    end
end
