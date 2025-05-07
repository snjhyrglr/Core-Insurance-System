class CreateDeposits < ActiveRecord::Migration[7.0]
  def change
    create_table :deposits do |t|
      t.references :reference_receipt, null: false, foreign_key: true
      t.string :deposit_attachment

      t.timestamps
    end
  end
end
