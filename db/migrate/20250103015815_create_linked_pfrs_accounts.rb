class CreateLinkedPfrsAccounts < ActiveRecord::Migration[7.0]
  def change
    create_table :linked_pfrs_accounts do |t|
      t.references :account, null: false, foreign_key: { to_table: :treasury_accounts }
      t.references :pfrs_account, null: false, foreign_key: { to_table: :treasury_pfrs_accounts }

      t.timestamps
    end
  end
end
