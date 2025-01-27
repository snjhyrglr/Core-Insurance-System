class AddInvoiceToBatchDependents < ActiveRecord::Migration[7.0]
  def change
    add_reference :batch_dependents, :invoice, foreign_key: {to_table: :treasury_cashier_entries}
  end
end
