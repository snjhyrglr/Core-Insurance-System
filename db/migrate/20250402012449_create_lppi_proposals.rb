class CreateLppiProposals < ActiveRecord::Migration[7.0]
  def change
    create_table :lppi_proposals do |t|
      t.references :cooperative#, null: false, foreign_key: true
      t.boolean :with_overage
      t.boolean :with_tpd
      t.boolean :with_adb
      t.boolean :with_add
      t.decimal :regular_rate, precision: 10, scale: 4
      t.decimal :total_regular_rate, precision: 10, scale: 4
      t.integer :overage_min_age
      t.integer :overage_max_age
      t.references :creator, polymorphic: true#, null: false
      t.references :editor, polymorphic: true#, null: false

      t.timestamps
    end
  end
end
