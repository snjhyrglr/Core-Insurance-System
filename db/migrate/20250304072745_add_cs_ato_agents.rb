class AddCsAtoAgents < ActiveRecord::Migration[7.0]
  def change
    add_reference :agents, :csa, foreign_key: { to_table: :employees }
    add_reference :benefits, :claim_type
  end
end
