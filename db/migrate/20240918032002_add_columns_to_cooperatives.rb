class AddColumnsToCooperatives < ActiveRecord::Migration[7.0]
  def change
    remove_column :cooperatives, :cooperative_type
    add_column :cooperatives, :category, :string
    add_column :cooperatives, :asset_size, :string
  end
end
