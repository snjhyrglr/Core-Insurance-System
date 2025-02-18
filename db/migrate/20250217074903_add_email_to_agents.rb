class AddEmailToAgents < ActiveRecord::Migration[7.0]
  def change
    add_column :agents, :email, :string

    execute <<-SQL
      ALTER TABLE agents
      ADD COLUMN name VARCHAR(255) AS (CONCAT(first_name, ' ', last_name)) VIRTUAL;
    SQL
  end
end
