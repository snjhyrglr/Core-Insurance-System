class AddCreatorIdOnGroupRemit < ActiveRecord::Migration[7.0]
  def change
    add_column :group_remits, :creator_id, :bigint, null: true
    add_foreign_key :group_remits, :users, column: :creator_id
    add_index :group_remits, :creator_id
  end
end
