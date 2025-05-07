class CreateHibRates < ActiveRecord::Migration[7.0]
  def change
    create_table :hib_rates do |t|
      t.integer :min_age
      t.integer :max_age
      t.decimal :natural_rate, precision: 10, scale: 4
      t.decimal :accident_rate, precision: 10, scale: 4

      t.timestamps
    end
  end
end
