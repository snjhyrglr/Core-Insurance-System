class AddCashAndCheckToTreasuryCashierEntries < ActiveRecord::Migration[7.0]
  def change
    add_column :treasury_cashier_entries, :cash, :boolean
    add_column :treasury_cashier_entries, :check, :boolean
  end
end
