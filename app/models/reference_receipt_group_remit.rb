class ReferenceReceiptGroupRemit < ApplicationRecord
  belongs_to :reference_receipt
  belongs_to :group_remit
  belongs_to :cashier_entry
  
  validates :amount, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :group_remit_id, uniqueness: { scope: :reference_receipt_id, message: "has already been assigned to this AR" }
end
