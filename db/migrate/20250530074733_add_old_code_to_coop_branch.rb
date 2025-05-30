class AddOldCodeToCoopBranch < ActiveRecord::Migration[7.0]
  def change
    add_column :coop_branches, :old_code, :string
  end
end
