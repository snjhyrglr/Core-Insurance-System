class AddReferencableToReferenceReceiptGroupRemits < ActiveRecord::Migration[7.0]
  def change
    add_reference :reference_receipt_group_remits, :referencable, polymorphic: true
  end
end
