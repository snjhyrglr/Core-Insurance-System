class AddColumnsToNonlifeInvoiceRequests < ActiveRecord::Migration[7.0]
  def change
    add_column :nonlife_invoice_requests, :fao, :string
    add_column :nonlife_invoice_requests, :coop_branch, :string
  end
end
