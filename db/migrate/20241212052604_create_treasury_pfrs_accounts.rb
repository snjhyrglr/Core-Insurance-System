class CreateTreasuryPfrsAccounts < ActiveRecord::Migration[7.0]
  def change
    create_table :treasury_pfrs_accounts do |t|
      t.string :name
      t.integer :account_type
      t.string :code
      t.string :parent_code
      t.integer :children

      t.timestamps
    end
  end
end
