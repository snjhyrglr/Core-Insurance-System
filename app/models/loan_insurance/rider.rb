class LoanInsurance::Rider < ApplicationRecord
  validates_presence_of :rate_id, :benefit_id, :coverage_amount

  belongs_to :rate, class_name: "LoanInsurance::Rate"
  belongs_to :benefit
end
