class AddFstToNonlifeInvoiceRequest < ActiveRecord::Migration[7.0]
  def change
    add_column :nonlife_invoice_requests, :fst, :decimal
    add_reference :loan_insurance_rates, :creator_id, foreign_key: { to_table: :users }
    add_reference :loan_insurance_rates, :editor_id, foreign_key: { to_table: :users }
  end
end
