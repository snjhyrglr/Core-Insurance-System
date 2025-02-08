class Claims::ClaimApprover < ApplicationRecord
  belongs_to :process_claim
  belongs_to :authority_level, optional: true
  belongs_to :user

  enum approver_type: {
    processor: 0,
    evaluator: 1,
    approver: 2
  }
end
