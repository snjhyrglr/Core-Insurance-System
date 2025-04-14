class AddAccountableToAccountingVouchers < ActiveRecord::Migration[7.0]
  def change
    add_column :accounting_vouchers, :treasury_account_type, :string
  end
end
