class Claims::ClaimCoverageReinsurance < ApplicationRecord
  belongs_to :claim_reinsurance
  belongs_to :claim_coverage
  belongs_to :reinsurer, optional: true


  enum status: {
    filed: 0,
    recovered: 1,
    denied: 2,
    unreported: 3
  }
end
