class AddOrNoToTransmittalOrs < ActiveRecord::Migration[7.0]
  def change
    add_column :transmittal_ors, :receipt_number, :string
  end
end
