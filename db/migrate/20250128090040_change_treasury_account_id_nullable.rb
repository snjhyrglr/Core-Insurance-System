class ChangeTreasuryAccountIdNullable < ActiveRecord::Migration[7.0]
  def change
    change_column_null :treasury_cashier_entries, :treasury_account_id, true
  end
end
