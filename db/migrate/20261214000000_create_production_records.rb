class CreateProductionRecords < ActiveRecord::Migration[8.1]
  def change
    create_table :production_records do |t|
      t.date :recorded_on, null: false
      t.string :product_type, null: false
      t.string :size, null: false
      t.integer :quantity # 端数のときは空
      t.integer :grams, null: false
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
end
