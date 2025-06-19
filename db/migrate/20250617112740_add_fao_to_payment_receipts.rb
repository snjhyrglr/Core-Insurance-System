class AddFaoToPaymentReceipts < ActiveRecord::Migration[7.0]
  def change
    add_column :payment_receipts, :fao, :string
  end
end
