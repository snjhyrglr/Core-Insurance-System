class AddInvoiceToPayments < ActiveRecord::Migration[7.0]
  def change
    add_reference :payments, :cashier_entry, foreign_key: { to_table: :treasury_cashier_entries }, index: true
    remove_column :payments, :or_number, :integer, if_exists: true
    remove_column :payments, :or_date, :date, if_exists: true
    remove_reference :payment_receipts, :invoice, foreign_key: { to_table: :treasury_cashier_entries }, if_exists: true
  end
end
