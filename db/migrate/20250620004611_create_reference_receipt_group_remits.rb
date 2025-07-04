class CreateReferenceReceiptGroupRemits < ActiveRecord::Migration[7.0]
  def change
    create_table :reference_receipt_group_remits do |t|
      t.references :reference_receipt, null: false, foreign_key: true
      t.references :group_remit, null: false, foreign_key: true

      t.timestamps
    end
  end
end
