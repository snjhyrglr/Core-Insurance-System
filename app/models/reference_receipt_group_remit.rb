class ReferenceReceiptGroupRemit < ApplicationRecord
  belongs_to :reference_receipt
  belongs_to :group_remit, optional: true
  belongs_to :referencable, polymorphic: true

  validates :amount,
  presence: true,
  numericality: { greater_than_or_equal_to: 0 },
  if: :amount_required?

  validates :amount,
    numericality: { greater_than_or_equal_to: 0 },
    allow_nil: true,
    unless: :amount_required?

  # validates :group_remit_id, uniqueness: { scope: :reference_receipt_id, message: "has already been assigned to this AR" }

  def amount_required?
    reference_receipt&.ar_type.in?(["Payment", "Payment with validation"])
  end
end
