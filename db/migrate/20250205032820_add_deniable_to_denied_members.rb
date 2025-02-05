class AddDeniableToDeniedMembers < ActiveRecord::Migration[7.0]
  def change
    add_column :denied_members, :last_name, :string
    add_column :denied_members, :first_name, :string
    add_column :denied_members, :middle_name, :string
    remove_column :denied_members, :name
  end
end
