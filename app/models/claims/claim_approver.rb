class Claims::ClaimApprover < ApplicationRecord
  belongs_to :process_claim, class_name: "Claims::ProcessClaim"
  belongs_to :authority_level, optional: true
  belongs_to :user
  validates :user, uniqueness: { scope: :process_claim, alert: "has already been assigned to this process claim" }

  enum approver_type: {
    processor: 0,
    evaluator: 1,
    approver: 2
  }
end
