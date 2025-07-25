class AddReferencableToReferenceReceiptGroupRemits < ActiveRecord::Migration[7.0]
  def change
    add_reference :reference_receipt_group_remits, :referencable, polymorphic: true
    change_column_null :reference_receipt_group_remits, :group_remit_id, true
    remove_index :reference_receipt_group_remits, name: :index_unique_receipt_agreement_plan
  end
end
