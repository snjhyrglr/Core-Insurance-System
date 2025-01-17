class AddMoaNameToAgreements < ActiveRecord::Migration[7.0]
  def change
    add_column :agreements, :moa_name, :string
  end
end
