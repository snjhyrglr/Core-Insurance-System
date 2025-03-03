class CreatePfrsCohorts < ActiveRecord::Migration[7.0]
  def change
    create_table :pfrs_cohorts do |t|
      t.string :name
      t.integer :year
      t.integer :profitability_group

      t.timestamps
    end
  end
end
