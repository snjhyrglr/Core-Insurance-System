class AddCommissionRateToTreasuryCashierEntries < ActiveRecord::Migration[7.0]
  def change
    add_column :treasury_cashier_entries, :commission_rate, :decimal, default: 0, precision: 5, scale: 2
  end
end
