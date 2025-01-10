class AddLedgerToPfrsLedgers < ActiveRecord::Migration[7.0]
  def change
    add_reference :pfrs_general_ledgers, :ledger, foreign_key: {to_table: :general_ledgers}
    remove_column :pfrs_general_ledgers, :ledgerable_id, :bigint
    remove_column :pfrs_general_ledgers, :ledgerable_type, :string
    remove_column :pfrs_general_ledgers, :particulars, :text
    remove_column :pfrs_general_ledgers, :amount, :decimal
    remove_column :pfrs_general_ledgers, :transaction_date, :date
  end
end
