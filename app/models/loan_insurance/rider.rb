class LoanInsurance::Rider < ApplicationRecord
  validates_presence_of :rate_id, :benefit_id, :coverage_amount

  belongs_to :rate, class_name: "LoanInsurance::Rate"
  belongs_to :benefit

  after_create_commit -> { broadcast_prepend_later_to "loan_insurance_riders",
    partial: "loan_insurance/riders/rider",
    locals: { rate: rate ,rider: self },
    target: "riders"
  }

  after_update_commit -> { broadcast_replace_later_to "loan_insurance_riders",
    partial: "loan_insurance/riders/rider",
    locals: { rate: rate, rider: self }
  }

  after_destroy_commit -> { broadcast_remove_to "loan_insurance_riders" }
end
