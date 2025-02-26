class CreatePfrsInsuranceContracts < ActiveRecord::Migration[7.0]
  def change
    create_table :pfrs_insurance_contracts do |t|
      t.references :contractable, polymorphic: true, null: false
      t.references :pfrs_cohort, null: false, foreign_key: true
      t.date :start_date
      t.date :end_date
      t.integer :term
      t.decimal :total_premium, precision: 15, scale: 2
      t.decimal :discount_rate, precision: 5, scale: 3
      t.integer :measure_model
      t.integer :status, default: 0
      t.decimal :coop_sf, precision: 10, scale: 2
      t.decimal :agent_sf, precision: 5, scale: 2
      

      t.timestamps
    end
  end
end
