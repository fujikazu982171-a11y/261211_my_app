class ProductionRecordsController < ApplicationController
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

  private
    def record_params
      params.expect(production_record: %i[recorded_on product_type size quantity grams])
    end
end
