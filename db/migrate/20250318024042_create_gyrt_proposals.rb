class CreateGyrtProposals < ActiveRecord::Migration[7.0]
  def change
    create_table :gyrt_proposals do |t|
      t.references :cooperative#, null: false, foreign_key: true
      t.decimal :ave_age, precision: 10, scale: 3
      t.decimal :member_count
      t.integer :age_range, precision: 10, scale: 3
      t.decimal :coop_comm, precision: 10, scale: 3
      t.decimal :agent_comm, precision: 10, scale: 3
      t.decimal :total_prem, precision: 10, scale: 3

      t.timestamps
    end
  end
end
