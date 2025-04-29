class AddPolicyNumberToTreasuryCashierEntries < ActiveRecord::Migration[7.0]
  def change
    add_column :treasury_cashier_entries, :policy_number, :string
  end
end
