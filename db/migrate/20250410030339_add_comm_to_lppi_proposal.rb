class AddCommToLppiProposal < ActiveRecord::Migration[7.0]
  def change
    add_column :lppi_proposals, :agent_comm_regular, :decimal, precision: 10, scale: 4
    add_column :lppi_proposals, :coop_comm_regular, :decimal, precision: 10, scale: 4
    # Ex:- add_column("admin_users", "username", :string, :limit =>25, :after => "email")
  end
end
