class FixCreatorInRates < ActiveRecord::Migration[7.0]
  def change
    remove_reference :loan_insurance_rates, :creator_id
    remove_reference :loan_insurance_rates, :editor_id

    add_reference :loan_insurance_rates, :creator, foreign_key: { to_table: :users }
    add_reference :loan_insurance_rates, :editor, foreign_key: { to_table: :users }
  end
end
