class CreatePfrsGenLedgers < ActiveRecord::Migration[7.0]
  def change
    create_table :pfrs_gen_ledgers do |t|
      t.references :ledgerable, polymorphic: true, null: false
      t.date :transaction_date
      t.references :pfrs_ifrs_account, null: false, foreign_key: true
      t.references :treasury_account, null: false, foreign_key: true
      t.integer :entry_type
      t.decimal :amount, precision: 10, scale: 2
      t.integer :status, default: 0

      t.timestamps
    end
  end
end
