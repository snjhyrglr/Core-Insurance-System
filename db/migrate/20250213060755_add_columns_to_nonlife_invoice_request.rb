class AddColumnsToNonlifeInvoiceRequest < ActiveRecord::Migration[7.0]
  def change
    add_column :nonlife_invoice_requests, :dst, :decimal, precision: 10, scale: 2
    add_column :nonlife_invoice_requests, :lgt, :decimal, precision: 10, scale: 2
    add_column :nonlife_invoice_requests, :pt, :decimal, precision: 10, scale: 2
    add_column :nonlife_invoice_requests, :ra, :decimal, precision: 10, scale: 2
    add_column :nonlife_invoice_requests, :coc_vf, :decimal, precision: 10, scale: 2
    add_column :nonlife_invoice_requests, :coc_sys, :decimal, precision: 10, scale: 2
    add_column :nonlife_invoice_requests, :coc_oth, :decimal, precision: 10, scale: 2
    add_column :nonlife_invoice_requests, :coc_bc, :decimal, precision: 10, scale: 2
    add_column :nonlife_invoice_requests, :nf, :decimal, precision: 10, scale: 2
    add_column :nonlife_invoice_requests, :sf, :decimal, precision: 10, scale: 2
    add_column :nonlife_invoice_requests, :oth, :decimal, precision: 10, scale: 2
  end
end
