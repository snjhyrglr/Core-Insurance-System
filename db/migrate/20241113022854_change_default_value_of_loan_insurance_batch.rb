class ChangeDefaultValueOfLoanInsuranceBatch < ActiveRecord::Migration[7.0]
  def change
    change_column_default :loan_insurance_batches, :system_premium, 0.0
  end
end
