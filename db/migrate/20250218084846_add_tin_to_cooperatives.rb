class AddTinToCooperatives < ActiveRecord::Migration[7.0]
  def change
    add_column :cooperatives, :tin, :string
  end
end
