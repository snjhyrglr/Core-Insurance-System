class AddWithPaymentReceiptToTreasuryCashierEntries < ActiveRecord::Migration[7.0]
  def change
    add_reference :payment_receipts, :invoice, foreign_key: {to_table: :treasury_cashier_entries}
  end
end
