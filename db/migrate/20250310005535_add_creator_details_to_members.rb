class AddCreatorDetailsToMembers < ActiveRecord::Migration[7.0]
  def change
    add_column :coop_members, :created_by, :integer
    add_column :coop_members, :creator_type, :string
    add_column :coop_members, :updated_by, :integer
    add_column :coop_members, :updator_type, :string
    add_column :coop_members, :import_type, :integer
  end
end
