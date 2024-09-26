class AddDetailsToDeniedEnrollees < ActiveRecord::Migration[7.0]
  def change
    add_column :denied_enrollees, :first_name, :string
    add_column :denied_enrollees, :middle_name, :string
    add_column :denied_enrollees, :last_name, :string
    add_column :denied_enrollees, :birthdate, :date
    add_column :denied_enrollees, :concern_type, :integer
    remove_column :denied_enrollees, :name, :string
  end
end
