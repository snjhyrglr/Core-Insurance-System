class CreateReferenceReceipts < ActiveRecord::Migration[7.0]
  def change
    create_table :reference_receipts do |t|
      t.string :ref_no
      t.date :ref_date
      t.decimal :amount
      t.references :created_by, foreign_key: { to_table: :users }
      t.references :group_remit, foreign_key: true

      t.timestamps
    end
  end
end
