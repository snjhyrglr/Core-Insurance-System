class AddColumnsToPaymentReceipts < ActiveRecord::Migration[7.0]
  def change
    add_column :payment_receipts, :receipt_no, :integer
    add_reference :payment_receipts, :account, null: false, foreign_key: {to_table: :treasury_accounts}
    add_column :payment_receipts, :particulars, :text
  end
end
