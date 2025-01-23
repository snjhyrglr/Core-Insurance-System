class CreatePfrsCoverages < ActiveRecord::Migration[7.0]
  def change
    create_table :pfrs_coverages do |t|
      t.references :batchable, polymorphic: true, null: false
      t.references :pfrs_ifrs_group, null: false, foreign_key: true
      t.date :start_date
      t.date :end_date
      t.decimal :premium, precision: 10, scale: 2
      t.decimal :monthly_rate, precision: 10, scale: 2
      t.integer :pfrs_type

      t.timestamps
    end
  end
end
