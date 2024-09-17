class Claims::ClaimReinsurance < ApplicationRecord
  after_initialize :set_default_status, if: :new_record?
  belongs_to :process_claim, class_name: "Claims::ProcessClaim"
  belongs_to :user
  has_many :claim_coverage_reinsurances, dependent: :destroy, class_name: "Claims::ClaimCoverageReinsurance"

  enum status: {
    pending: 0,
    accomplished: 1
  }

  enum recover: {
    recovered: 0,
    processing: 1
  }

  def set_default_status
    self.recover= :processing
    self.date_request= Date.today
  end
end
