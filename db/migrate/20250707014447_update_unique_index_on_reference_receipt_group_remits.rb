class UpdateUniqueIndexOnReferenceReceiptGroupRemits < ActiveRecord::Migration[7.0]
  def change
    remove_index :reference_receipt_group_remits, name: :index_unique_receipt_agreement

    add_index :reference_receipt_group_remits,
              [:reference_receipt_id, :agreement_id, :plan],
              unique: true,
              name: :index_unique_receipt_agreement_plan
  end
end
