class CreateDeniedAgreements < ActiveRecord::Migration[7.0]
  def change
    create_table :denied_agreements do |t|
      t.references :cooperative, null: false, foreign_key: true
      t.string :reason
      t.references :plan, null: false, foreign_key: true

      t.timestamps
    end
  end
end
