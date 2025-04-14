class CreateReports < ActiveRecord::Migration[7.0]
  def change
    create_table :reports do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name
      t.integer :status
      t.integer :report_type
      t.string :job_id
      t.string :file_path
      t.string :error_message
      t.timestamp :job_done_at

      t.timestamps
    end
  end
end
