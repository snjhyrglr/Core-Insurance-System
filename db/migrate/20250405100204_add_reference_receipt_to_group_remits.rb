class AddReferenceReceiptToGroupRemits < ActiveRecord::Migration[7.0]
  def change
    add_reference :group_remits, :reference_receipt, foreign_key: true, null: true
  end
end
