class AddCodeToEmployees < ActiveRecord::Migration[7.0]
  def change
    add_column :employees, :code, :string
  end
end
