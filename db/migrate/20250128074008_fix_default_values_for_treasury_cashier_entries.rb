class FixDefaultValuesForTreasuryCashierEntries < ActiveRecord::Migration[7.0]
  def change
    change_column_default :treasury_cashier_entries, :vat_exempt, 0.0
    change_column_default :treasury_cashier_entries, :zero_rated, 0.0
  end
end
