class Treasury::InvoiceReceipt < ApplicationRecord
  self.table_name = "invoice_receipts"

  belongs_to :invoice, class_name: "Treasury::CashierEntry"
  belongs_to :payment_receipt
end
