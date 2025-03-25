class CreateMemberAgeDistributions < ActiveRecord::Migration[7.0]
  def change
    create_table :member_age_distributions do |t|
      t.references :gyrt_proposal#, null: false, foreign_key: true
      t.references :gyrt_rate#, null: false, foreign_key: true
      t.integer :member_count
      t.integer :age
      t.decimal :distri_rate, precision: 10, scale: 5 

      t.timestamps
    end
  end
end
