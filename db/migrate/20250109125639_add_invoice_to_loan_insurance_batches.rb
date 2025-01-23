class AddInvoiceToLoanInsuranceBatches < ActiveRecord::Migration[7.0]
  def change
    add_reference :loan_insurance_batches, :invoice, foreign_key: {to_table: :treasury_cashier_entries}
    add_reference :batches, :invoice, foreign_key: {to_table: :treasury_cashier_entries}
  end
end
