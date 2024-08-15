class CreateTeamDistricts < ActiveRecord::Migration[7.0]
  def change
    create_table :team_districts do |t|
      t.references :team, null: false, foreign_key: true
      t.references :cooperative, null: false, foreign_key: true
      t.references :coop_branch, null: false, foreign_key: true

      t.timestamps
    end
  end
end
