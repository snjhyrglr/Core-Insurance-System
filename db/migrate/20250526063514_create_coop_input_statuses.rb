class CreateCoopInputStatuses < ActiveRecord::Migration[7.0]
  def change
    create_table :coop_input_statuses do |t|
      t.references :group_remit, null: false, foreign_key: true
      t.references :coop_branch, null: false, foreign_key: true
      t.string :status

      t.timestamps
    end
  end
end
