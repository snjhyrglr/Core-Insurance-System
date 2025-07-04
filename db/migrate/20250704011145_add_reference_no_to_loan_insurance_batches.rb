class AddReferenceNoToLoanInsuranceBatches < ActiveRecord::Migration[7.0]
  def change
    add_column :loan_insurance_batches, :reference_no, :string
  end
end
