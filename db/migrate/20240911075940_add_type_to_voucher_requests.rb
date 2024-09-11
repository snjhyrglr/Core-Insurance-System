class AddTypeToVoucherRequests < ActiveRecord::Migration[7.0]
  def change
    change_column :voucher_requests, :amount, :decimal, precision: 15, scale: 2
  end
end
