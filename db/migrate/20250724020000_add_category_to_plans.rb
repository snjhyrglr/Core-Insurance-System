class AddCategoryToPlans < ActiveRecord::Migration[7.0]
  def change
    add_column :plans, :category, :integer, default: 0
  end
end
