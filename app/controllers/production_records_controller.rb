class ProductionRecordsController < ApplicationController
  LIST_LIMIT = 50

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
    @record = ProductionRecord.new(recorded_on: Date.current)
  end

  def create
    # 登録した人は入力させず、ログインしている人にする
    @record = Current.user.production_records.new(record_params)

    if @record.save
      redirect_to root_path, notice: "#{@record.summary}を登録しました", status: :see_other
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
    def record_params
      params.expect(production_record: %i[recorded_on product_type size quantity grams])
    end
end
