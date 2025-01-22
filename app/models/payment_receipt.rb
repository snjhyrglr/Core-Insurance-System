class PaymentReceipt < ApplicationRecord
  belongs_to :payment
  belongs_to :invoice, class_name: "Treasury::CashierEntry", foreign_key: "invoice_id"

  enum status: { accepted: 1, rejected: 2 }
end
