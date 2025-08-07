class RenameColumnsInTreasuryAccounts < ActiveRecord::Migration[7.0]
  def change
    add_column :treasury_accounts, :ref_parent_code, :string
    add_column :treasury_accounts, :ref_code, :string
    add_column :nonlife_accounts, :ref_code, :string
    add_column :nonlife_accounts, :ref_parent_code, :string
  end
end
