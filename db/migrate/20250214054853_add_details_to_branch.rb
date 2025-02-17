class AddDetailsToBranch < ActiveRecord::Migration[7.0]
  def change
    add_reference :branches, :geo_region
    add_reference :branches, :geo_province
    add_reference :branches, :geo_municipality
    add_reference :branches, :geo_barangay
    add_column :branches, :street, :string 
    add_column :branches, :tel_no, :string
    add_column :branches, :tin, :string
  end
end
