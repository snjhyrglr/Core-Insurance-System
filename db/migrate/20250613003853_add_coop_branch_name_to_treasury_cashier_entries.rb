class AddCoopBranchNameToTreasuryCashierEntries < ActiveRecord::Migration[7.0]
  def change
    add_column :treasury_cashier_entries, :coop_branch_name, :string
  end
end
