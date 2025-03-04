class AddCosoIdToTeams < ActiveRecord::Migration[7.0]
  def change
    add_reference :teams, :coso, foreign_key: { to_table: :employees }#, null: false, foreign_key: true
    #Ex:- add_column("admin_users", "username", :string, :limit =>25, :after => "email")
  end
end
