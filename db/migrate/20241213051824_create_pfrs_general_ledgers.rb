class CreatePfrsGeneralLedgers < ActiveRecord::Migration[7.0]
  def change
    create_table :pfrs_general_ledgers do |t|
      t.references :ledgerable, polymorphic: true, null: false
      t.references :account, null: false, foreign_key: { to_table: :treasury_pfrs_accounts }
      t.text :particulars
      t.integer :ledger_type
      t.decimal :amount, precision: 15, scale: 2
      t.date :transaction_date

      t.timestamps
    end
  end
end
