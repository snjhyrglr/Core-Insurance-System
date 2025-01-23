class CreatePfrsIfrsGroups < ActiveRecord::Migration[7.0]
  def change
    create_table :pfrs_ifrs_groups do |t|
      t.integer :group_type
      t.date :end_date

      t.timestamps
    end
  end
end
