class RemoveReferenceReceiptIdFromGroupRemits < ActiveRecord::Migration[7.0]
  def change
    remove_reference :group_remits, :reference_receipt, null: false, foreign_key: true
  end
end
