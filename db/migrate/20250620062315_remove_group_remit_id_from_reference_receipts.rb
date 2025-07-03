class RemoveGroupRemitIdFromReferenceReceipts < ActiveRecord::Migration[7.0]
  def change
    remove_column :reference_receipts, :group_remit_id, :integer
  end
end
