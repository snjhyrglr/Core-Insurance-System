class CreateLoanInsuranceRiders < ActiveRecord::Migration[7.0]
  def change
    create_table :loan_insurance_riders do |t|
      t.references :rate, null: false, foreign_key: { to_table: :loan_insurance_rates }
      t.references :benefit, null: false, foreign_key: true
      t.decimal :coverage_amount
      t.decimal :premium

      t.timestamps
    end
  end
end
