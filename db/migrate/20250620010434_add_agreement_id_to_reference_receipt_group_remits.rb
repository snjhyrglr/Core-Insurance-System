class AddAgreementIdToReferenceReceiptGroupRemits < ActiveRecord::Migration[7.0]
  def change
    add_reference :reference_receipt_group_remits, :agreement, foreign_key: true

    add_index :reference_receipt_group_remits, [:reference_receipt_id, :agreement_id],
              unique: true,
              name: "index_unique_receipt_agreement"
  end
end
