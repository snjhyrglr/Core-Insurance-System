class AddAmountToReferenceReceiptGroupRemits < ActiveRecord::Migration[7.0]
  def change
    unless column_exists?(:reference_receipt_group_remits, :amount)
      add_column :reference_receipt_group_remits, :amount, :decimal, precision: 15, scale: 2
    end
  end
end
