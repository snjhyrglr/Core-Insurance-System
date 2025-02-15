class AddDatesToPaymentReceipts < ActiveRecord::Migration[7.0]
  def change
    add_column :payment_receipts, :cancelled_date, :date
    add_column :payment_receipts, :post_date, :date
    add_reference :payment_receipts, :branch, foreign_key: true
    add_column :payment_receipts, :product_category, :integer, default: 0
    add_column :payment_receipts, :vatable, :boolean, default: false
    add_column :payment_receipts, :payor, :string
    add_column :payment_receipts, :payor_address, :string
    add_column :payment_receipts, :payor_tin, :string
  end
end
