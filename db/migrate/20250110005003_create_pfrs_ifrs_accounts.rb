class CreatePfrsIfrsAccounts < ActiveRecord::Migration[7.0]
  def change
    create_table :pfrs_ifrs_accounts do |t|
      t.string :name
      t.string :code
      t.integer :account_type

      t.timestamps
    end
  end
end
