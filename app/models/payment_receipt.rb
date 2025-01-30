class PaymentReceipt < ApplicationRecord
  belongs_to :payment
  has_many :invoices, class_name: "Treasury::CashierEntries", foreign_key: "invoice_id"

  enum status: { accepted: 1, rejected: 2 }
end
