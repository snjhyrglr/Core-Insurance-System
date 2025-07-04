class RemoveAmountFromReferenceReceipts < ActiveRecord::Migration[7.0]
  def change
    remove_column :reference_receipts, :amount, :decimal
  end
end
