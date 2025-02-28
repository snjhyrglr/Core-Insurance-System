class Pfrs::InsuranceContract < ApplicationRecord
  belongs_to :contractable, polymorphic: true
  belongs_to :cohort, class_name: "Pfrs::Cohort", optional: true, foreign_key: "pfrs_cohort_id"
  
  
  # belongs_to :discount_rate, class_name: "Pfrs::DiscountRate", optional: true, foreign_key: "pfrs_discount_rate_id"
  has_many :fulfillment_cash_flows, class_name: "Pfrs::FulfillmentCashFlow", dependent: :destroy
  has_one :contractual_service_margin
  has_many :revenue_recognitions

  before_create :assign_discount_rate
  before_create :assign_measurement_model
  after_create :initialize_fulfillment_cash_flows
  after_save :assign_cohort

  enum measure_model: {
    gmm: 0,
    paa: 1
  }

  enum status: {
    un_posted: 0,
    posted: 1
  }

  def to_s 
    self.contractable.coop_member.full_name
  end

  private

  def assign_cohort
    cohort_year = self.start_date.year
    # self.initialize_fulfillment_cash_flows
    profitability = calculate_profitability
    insurance_contract = self
    cohort = Pfrs::Cohort.find_or_create_by(year: cohort_year, profitability_group: profitability)
    insurance_contract.update!(cohort: cohort)
    # self.save!
  end
  
  def assign_measurement_model
    self.measure_model = self.term > 12 ? 0 : 1
    # if self.measurement_model == :gmm 
    #   self.initialize_fulfillment_cash_flows
    # end
  end

  def initialize_fulfillment_cash_flows
    # Create expected premium inflows
    Pfrs::FulfillmentCashFlow.create!(
      insurance_contract: self,
      cash_flow_type: "premium inflow",
      amount: total_premium,
      expected_date: start_date,
      present_value: discounted_value(total_premium, start_date)
    )

    # Estimate claims outflows (e.g., assume 80% of premium goes to claims)
    estimated_claims = total_premium * 0.8
    Pfrs::FulfillmentCashFlow.create!(
      insurance_contract: self,
      cash_flow_type: "claims outflow",
      amount: estimated_claims,
      expected_date: end_date,
      present_value: discounted_value(estimated_claims, end_date)
    )

    # Example: Acquisition costs (assume 5% of premium)
    # acquisition_costs = total_premium * 0.05
    acquisition_costs = self.coop_sf
    Pfrs::FulfillmentCashFlow.create!(
      insurance_contract: self,
      cash_flow_type: "acquisition cost",
      amount: acquisition_costs,
      expected_date: start_date,
      present_value: discounted_value(acquisition_costs, start_date)
    )
  end

  def discounted_value(amount, date)
    years_to_discount = (date - Date.today).to_f / 365
    discount_factor = (1 / (1 + discount_rate) ** years_to_discount)
    amount * discount_factor
  end

  def calculate_profitability
    premium_inflows = fulfillment_cash_flows.where(cash_flow_type: "premium inflow").sum(&:present_value)
    claims_outflows = fulfillment_cash_flows.where(cash_flow_type: "claims outflow").sum(&:present_value)
  
    if claims_outflows > premium_inflows
      0 # Loss-making contract
    elsif premium_inflows > (claims_outflows * 1.2) # Profitable if premiums exceed claims by 20%
      1
    else
      2
    end
  end

  def assign_discount_rate
    self.discount_rate = Pfrs::DiscountRate.find_by(year: self.start_date.year)&.rate || 0.05
  end
end
