class RemoveFullNameFromAgents < ActiveRecord::Migration[7.0]
  def change
    remove_column :agents, :full_name, :string
  end
end
