class CreatePfrsRevenueRecognitions < ActiveRecord::Migration[7.0]
  def change
    create_table :pfrs_revenue_recognitions do |t|
      t.references :pfrs_insurance_contract, null: false, foreign_key: true
      t.date :period_start
      t.date :period_end
      t.decimal :recognize_revenue, precision: 10, scale: 2

      t.timestamps
    end
  end
end
