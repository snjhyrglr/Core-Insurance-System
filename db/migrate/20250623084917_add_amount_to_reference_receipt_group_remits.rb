class AddAmountToReferenceReceiptGroupRemits < ActiveRecord::Migration[7.0]
  def change
    add_column :reference_receipt_group_remits, :amount, :decimal, precision: 10, scale: 2
  end
end
