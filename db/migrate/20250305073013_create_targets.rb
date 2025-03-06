class CreateTargets < ActiveRecord::Migration[7.0]
  def change
    create_table :targets do |t|
      t.references :agent, null: false, foreign_key: true
      t.references :plan, null: false, foreign_key: true
      t.references :geo_region, null: false, foreign_key: true
      t.references :territory, null: false, foreign_key: true
      t.decimal :amount, precision: 15, scale: 2

      t.timestamps
    end
  end
end
