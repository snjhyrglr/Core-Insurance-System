class AddAgreementIdToReferenceReceiptGroupRemits < ActiveRecord::Migration[7.0]
  def change
    unless column_exists?(:reference_receipt_group_remits, :agreement_id)
      add_reference :reference_receipt_group_remits, :agreement, foreign_key: true
    end

    unless index_exists?(:reference_receipt_group_remits, [:reference_receipt_id, :agreement_id], name: "index_unique_receipt_agreement")
      add_index :reference_receipt_group_remits, [:reference_receipt_id, :agreement_id],
                unique: true,
                name: "index_unique_receipt_agreement"
    end
  end
end
