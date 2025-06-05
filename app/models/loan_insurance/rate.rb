class LoanInsurance::Rate < ApplicationRecord
  before_save :set_rates
  validates_presence_of :min_age, :max_age, :annual_rate, :min_amount, :max_amount, :coop_sf, :agent_sf, :nel, :nml,
                        :contestability

  belongs_to :agreement
  has_many :batches, class_name: "LoanInsurance::Batch", foreign_key: "loan_insurance_rate_id"
  # has_many :details, class_name: "LoanInsurance::Detail", dependent: :destroy
  has_many :riders, class_name: "LoanInsurance::Rider", dependent: :destroy

  scope :with_coop_service_fee, -> { where("coop_sf > ?", 0) }

  def set_rates
    self.monthly_rate = annual_rate / 12
    self.daily_rate = annual_rate / 365
  end

  def total_rate
    rider_rates = 0
    if riders.present? 
      riders.each do |rider|
        rider_rates += rider.annual_prem_rate&.to_f
      end
    end
    annual_rate + rider_rates
  end
end
