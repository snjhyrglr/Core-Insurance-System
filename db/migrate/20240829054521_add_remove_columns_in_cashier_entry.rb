class AddRemoveColumnsInCashierEntry < ActiveRecord::Migration[7.0]
  def change
    remove_reference :treasury_cashier_entries, :agreement
    add_reference :treasury_cashier_entries, :group_remit, null: true 
  end
end
