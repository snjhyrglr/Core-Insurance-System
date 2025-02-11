class AddColumnsForBranch < ActiveRecord::Migration[7.0]
  def change
    add_column :claim_approvers, :approver_type, :integer
    add_reference :geo_regions, :branch
    add_reference :branches, :territory
    add_reference :cooperatives, :branch
    add_reference :cooperatives, :creator, foreign_key: {to_table: :users}
  end
end
