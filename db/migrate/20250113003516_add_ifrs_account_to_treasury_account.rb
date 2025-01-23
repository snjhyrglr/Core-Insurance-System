class AddIfrsAccountToTreasuryAccount < ActiveRecord::Migration[7.0]
  def change
    add_reference :treasury_accounts, :pfrs_ifrs_account
  end
end
