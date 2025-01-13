class PaymentReceipt < ApplicationRecord
  belongs_to :payment

  enum status: { accepted: 1, rejected: 2 }
end
