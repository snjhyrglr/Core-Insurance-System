class ModifyColumnsFromTreasuryCashierEntries < ActiveRecord::Migration[7.0]
  def change
    remove_reference :treasury_cashier_entries, :treasury_account, foreign_key: true
    remove_column :treasury_cashier_entries, :branch, :integer
    add_reference :treasury_cashier_entries, :editor, foreign_key: {to_table: :users}
  end
end
