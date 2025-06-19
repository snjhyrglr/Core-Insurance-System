class Treasury::InvoiceReceipt < ApplicationRecord
  self.table_name = "invoice_receipts"

  belongs_to :invoice, class_name: "Treasury::CashierEntry"
  belongs_to :payment_receipt
  after_create :reindex_invoice
  after_destroy :reindex_invoice

  private

  def reindex_invoice
    invoice.ms_index! if invoice
  end
end
