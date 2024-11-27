class AddCoopBranchToTreasuryCashierEntries < ActiveRecord::Migration[7.0]
  def change
    add_reference :treasury_cashier_entries, :coop_branch, foreign_key: true
  end
end
