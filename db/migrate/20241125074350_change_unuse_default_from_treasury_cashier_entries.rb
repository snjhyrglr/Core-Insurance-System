class ChangeUnuseDefaultFromTreasuryCashierEntries < ActiveRecord::Migration[7.0]
  def change
    change_column_default :treasury_cashier_entries, :unuse, from: nil, to: 0.0
    change_column_default :treasury_cashier_entries, :vat_exempt, from: nil, to: 0.0
    change_column_default :treasury_cashier_entries, :zero_rated, from: nil, to: 0.0

    add_column :treasury_cashier_entries, :overage_premium?, :boolean, default: false
  end
end
