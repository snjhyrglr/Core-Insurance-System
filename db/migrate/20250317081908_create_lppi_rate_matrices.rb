class CreateLppiRateMatrices < ActiveRecord::Migration[7.0]
  def change
    create_table :lppi_rate_matrices do |t|
      t.integer :min_age
      t.integer :max_age
      t.decimal :min_coverage, precision: 20, scale: 2
      t.decimal :max_coverage, precision: 20, scale: 2
      t.decimal :min_annual_rate, precision: 10, scale: 4
      t.decimal :max_annual_rate, precision: 10, scale: 4
      t.decimal :max_allowed_comm, precision: 10, scale: 4
      t.decimal :annual_rate_tpd, precision: 10, scale: 4
      t.decimal :annual_rate_add, precision: 10, scale: 4
      t.decimal :annual_rate_adb, precision: 10, scale: 4

      t.timestamps
    end
  end
end
