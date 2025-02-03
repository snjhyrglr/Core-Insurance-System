class ChangeAccountToAccountableFromPaymentReceipts < ActiveRecord::Migration[7.0]
  def change
    remove_reference :payment_receipts, :account
    add_reference :payment_receipts, :accountable, polymorphic: true
    add_column :payment_receipts, :deposit_date, :date
  end
end
