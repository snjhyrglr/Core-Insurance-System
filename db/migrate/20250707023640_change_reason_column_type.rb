class ChangeReasonColumnType < ActiveRecord::Migration[7.0]
  def change
    change_column :denied_members, :reason, :text
  end
end
