class AddPricipalAmountToLoanInsuranceRiders < ActiveRecord::Migration[7.0]
  def change
    add_column :loan_insurance_riders, :principal_amount, :boolean
  end
end
