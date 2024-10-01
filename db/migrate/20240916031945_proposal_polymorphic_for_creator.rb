class ProposalPolymorphicForCreator < ActiveRecord::Migration[7.0]
  def change
    remove_column :group_proposals, :agent_id
    add_reference :group_proposals, :creator, polymorphic: true
    #Ex:- add_column("admin_users", "username", :string, :limit =>25, :after => "email") :group_proposals, :creator_id#, null: false, foreign_key: true
  end
end
