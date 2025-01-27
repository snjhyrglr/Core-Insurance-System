class InvoiceRequestTracker < ApplicationRecord
  belongs_to :trackable, polymorphic: true
  belongs_to :invoice, class_name: "Treasury::CashierEntry", foreign_key: "invoice_id"
end
