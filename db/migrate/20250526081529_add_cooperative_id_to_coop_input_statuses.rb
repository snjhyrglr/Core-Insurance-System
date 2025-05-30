class AddCooperativeIdToCoopInputStatuses < ActiveRecord::Migration[7.0]
  def change
    add_column :coop_input_statuses, :cooperative_id, :bigint
  end
end
