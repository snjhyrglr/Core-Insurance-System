class AddCreatorToPaymentReceipts < ActiveRecord::Migration[7.0]
  def change
    add_reference :payment_receipts, :creator, foreign_key: {to_table: :users}
    add_reference :payment_receipts, :editor, foreign_key: {to_table: :users}
    change_column_default :payment_receipts, :status, 0
  end
end
