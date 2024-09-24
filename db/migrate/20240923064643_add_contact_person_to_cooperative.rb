class AddContactPersonToCooperative < ActiveRecord::Migration[7.0]
  def change
    add_column :cooperatives, :contact_person, :string, null: true
    add_column :cooperatives, :designation, :string, null: true
    #Ex:- add_column("admin_users", "username", :string, :limit =>25, :after => "email")
  end
end
