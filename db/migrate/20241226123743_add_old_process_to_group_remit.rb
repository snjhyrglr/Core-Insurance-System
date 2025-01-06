class AddOldProcessToGroupRemit < ActiveRecord::Migration[7.0]
  def change
    add_column :group_remits, :is_old_process, :boolean, default: true
  end
end
