class CreatePfrsDiscountRates < ActiveRecord::Migration[7.0]
  def change
    create_table :pfrs_discount_rates do |t|
      t.integer :year
      t.decimal :rate, precision: 5, scale: 3

      t.timestamps
    end
  end
end
