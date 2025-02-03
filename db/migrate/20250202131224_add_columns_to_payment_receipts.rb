class AddColumnsToPaymentReceipts < ActiveRecord::Migration[7.0]
  def change
    add_column :payment_receipts, :receipt_no, :integer
    add_reference :payment_receipts, :account, null: false, foreign_key: {to_table: :treasury_accounts}
    add_column :payment_receipts, :particulars, :text
    add_column :payment_receipts, :cash, :boolean
    add_column :payment_receipts, :check, :boolean
    remove_column :treasury_cashier_entries, :check, :boolean
    remove_column :treasury_cashier_entries, :cash, :boolean
  end
end
