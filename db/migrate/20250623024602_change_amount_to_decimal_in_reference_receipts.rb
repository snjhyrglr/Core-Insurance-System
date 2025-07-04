class ChangeAmountToDecimalInReferenceReceipts < ActiveRecord::Migration[7.0]
  def change
    change_column :reference_receipts, :amount, :decimal, precision: 10, scale: 2
  end
end
