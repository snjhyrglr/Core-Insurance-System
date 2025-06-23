class ReferenceReceiptGroupRemit < ApplicationRecord
  belongs_to :reference_receipt
  belongs_to :group_remit
  validates :group_remit_id, uniqueness: { scope: :reference_receipt_id, message: "has already been assigned to this AR" }

end
