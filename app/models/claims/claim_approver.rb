class Claims::ClaimApprover < ApplicationRecord
  belongs_to :process_claim
  belongs_to :authority_level
  belongs_to :user
end
