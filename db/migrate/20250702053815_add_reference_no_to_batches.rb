class AddReferenceNoToBatches < ActiveRecord::Migration[7.0]
  def change
    add_column :batches, :reference_no, :string
  end
end
