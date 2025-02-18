class RemoveEmailFromAgents < ActiveRecord::Migration[7.0]
  def change
    remove_column :agents, :email, :string
  end
end
