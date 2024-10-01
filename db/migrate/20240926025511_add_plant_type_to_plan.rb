class AddPlantTypeToPlan < ActiveRecord::Migration[7.0]
  def change
    add_column :plans, :plan_type, :integer
  end
end
