class AddArTypeToReferenceReceipts < ActiveRecord::Migration[7.0]
  def change
    add_column :reference_receipts, :ar_type, :string
  end
end
