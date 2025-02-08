class RemoveAccountsFromGeneralLedgers < ActiveRecord::Migration[7.0]
  def change
    remove_column :general_ledgers, :account_id
    add_reference :general_ledgers, :accountable, polymorphic: true, null: false
  end
end
