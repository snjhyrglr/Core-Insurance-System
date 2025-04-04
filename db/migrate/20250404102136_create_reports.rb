class CreateReports < ActiveRecord::Migration[7.0]
  def change
    create_table :reports do |t|
      t.references :user, null: false, foreign_key: true
      t.integer :status
      t.integer :report_type
      t.string :job_id
      t.timestamp :job_done_at
      t.string :file_path

      t.timestamps
    end
  end
end
