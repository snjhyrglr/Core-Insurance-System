class AddAgreementToCashierEntries < ActiveRecord::Migration[7.0]
  def change
    add_reference :treasury_cashier_entries, :agreement, null: true 
  end
end
