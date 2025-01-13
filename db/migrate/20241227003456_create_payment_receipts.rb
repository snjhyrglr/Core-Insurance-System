class CreatePaymentReceipts < ActiveRecord::Migration[7.0]
  def change
    create_table :payment_receipts do |t|
      t.references :payment#, null: false, foreign_key: true
      t.integer :status
      t.date :receipt_date
      t.decimal :amount, precision: 15, scale: 2

      t.timestamps
    end
  end
end
