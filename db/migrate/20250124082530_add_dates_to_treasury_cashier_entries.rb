class AddDatesToTreasuryCashierEntries < ActiveRecord::Migration[7.0]
  def change
    add_column :treasury_cashier_entries, :post_date, :date
    add_column :treasury_cashier_entries, :cancelled_date, :date
  end
end
