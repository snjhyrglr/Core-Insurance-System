class CreateNonlifeTreasuryAccounts < ActiveRecord::Migration[7.0]
  def change
    create_table :nonlife_accounts do |t|
      t.string :name
      t.integer :account_type
      t.string :code

      t.timestamps
    end
  end
end
