class CreateUnitAvails < ActiveRecord::Migration[7.0]
  def change
    create_table :unit_avails do |t|
      t.belongs_to :cooperative#, null: false, foreign_key: true
      t.belongs_to :plan#, null: false, foreign_key: true
      t.belongs_to :plan_unit#, null: false, foreign_key: true

      t.timestamps
    end
  end
end
