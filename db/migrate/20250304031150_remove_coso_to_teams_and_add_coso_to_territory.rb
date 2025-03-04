class RemoveCosoToTeamsAndAddCosoToTerritory < ActiveRecord::Migration[7.0]
  def change
    remove_reference :teams, :coso, foreign_key: { to_table: :employees }
    add_reference :territories, :coso, foreign_key: { to_table: :employees }
  end
end
