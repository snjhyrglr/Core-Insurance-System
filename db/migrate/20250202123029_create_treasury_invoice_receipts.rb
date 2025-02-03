class CreateTreasuryInvoiceReceipts < ActiveRecord::Migration[7.0]
  def change
    create_table :invoice_receipts do |t|
      t.references :invoice, null: false, foreign_key: {to_table: :treasury_cashier_entries}
      t.references :payment_receipt, null: false, foreign_key: true

      t.timestamps
    end
  end
end
