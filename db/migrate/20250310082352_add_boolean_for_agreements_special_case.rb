class AddBooleanForAgreementsSpecialCase < ActiveRecord::Migration[7.0]
  def change
    add_column :agreements, :special_case, :boolean, default: false
    #Ex:- add_column("admin_users", "username", :string, :limit =>25, :after => "email")
  end
end
