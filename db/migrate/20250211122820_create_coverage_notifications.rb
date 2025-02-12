class CreateCoverageNotifications < ActiveRecord::Migration[7.0]
  def change
    create_table :coverage_notifications do |t|
      t.references :coverageable, polymorphic: true#, null: false
      t.text :message
      t.references :creator, polymorphic: true#, null: false
      t.references :cooperative


      t.timestamps
    end
  end
end
