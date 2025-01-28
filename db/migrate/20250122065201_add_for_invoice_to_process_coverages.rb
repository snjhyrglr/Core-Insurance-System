class AddForInvoiceToProcessCoverages < ActiveRecord::Migration[7.0]
  def change
    add_column :process_coverages, :for_invoice, :boolean, default: false
  end
end
