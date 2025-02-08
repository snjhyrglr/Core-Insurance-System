class BatchDependent < ApplicationRecord
  include Calculate

  # validate :validate_age
  # batch.insurance_status
  enum insurance_status: {
    approved: 0,
    denied: 1,
    pending: 2,
    for_review: 3,
    for_reconsideration: 4,
    encoded: 5
  }

  belongs_to :batch
  belongs_to :member_dependent
  belongs_to :agreement_benefit
  belongs_to :invoice, class_name: "Treasury::CashierEntry", foreign_key: "invoice_id", optional: true

  has_many :batch_health_decs, as: :healthdecable, dependent: :destroy
  alias_attribute :health_declaration, :batch_health_decs
  # has_many :process_claims, as: :claimable, dependent: :destroy
  has_many :batch_remarks, as: :remarkable, dependent: :destroy


  alias_attribute :remarks, :batch_remarks

  delegate :full_name, to: :member_dependent
  # [relationship] is used to retrieve the value from the hash based on the given relationship parameter
  def insured_type(relationship)
    {
      "SPOUSE" => 2,
      "PARENT" => 3,
      "CHILD" => 4,
      "SIBLING" => 5
    }[relationship]
  end

  def self.count_dependents(batch_ids, type)
    case type
    when "approved" then where(batch_id: batch_ids, insurance_status: :approved).count
    when "denied" then where(batch_id: batch_ids, insurance_status: :denied).count
    when "pending" then where(batch_id: batch_ids, insurance_status: :pending).count
    when "all" then where(batch_id: batch_ids).count
    end
  end

  def self.total_premium_due(batch_ids, type)
    filtered_dependents = case type
    when "approved" then where(batch_id: batch_ids, insurance_status: :approved)
    when "denied" then where(batch_id: batch_ids, insurance_status: :denied)
    when "pending" then where(batch_id: batch_ids, insurance_status: :pending)
    when "all" then where(batch_id: batch_ids)
    end
    filtered_dependents.sum(&:premium)
  end

  def self.total_coop_sf(batch_ids, type)
    filtered_dependents = case type
    when "approved" then where(batch_id: batch_ids, insurance_status: :approved)
    when "denied" then where(batch_id: batch_ids, insurance_status: :denied)
    when "pending" then where(batch_id: batch_ids, insurance_status: :pending)
    when "all" then where(batch_id: batch_ids)
    end
    filtered_dependents.sum(&:coop_sf_amount)
  end

  def self.gross_prem(group_remit_id)
    joins(batch: { batch_group_remits: :group_remit}).where(group_remits: {id: group_remit_id}).where(insurance_status: :approved).sum(:premium)
  end

  def self.coop_sf_amt(group_remit_id)
    joins(batch: { batch_group_remits: :group_remit}).where(group_remits: {id: group_remit_id}).where(insurance_status: :approved).sum(:coop_sf_amount)
  end

  def self.agent_sf_amt(group_remit_id)
    joins(batch: { batch_group_remits: :group_remit}).where(group_remits: {id: group_remit_id}).where(insurance_status: :approved).sum(:agent_sf_amount)
  end

  def find_agreement_benefit(relationship)
    batch.agreement_benefit.dependents
    .joins(:relationship)
    .find_by(relationship: {name: relationship})
  end

  def get_benefits
    agreement_benefit.product_benefits
  end

  def und_net_prem
    premium - coop_sf_amount
  end

  def get_group_remit
    batch.group_remits.find_by(type: "Remittance")
  end

  def approval_checking
    if (agreement_benefit.min_age..agreement_benefit.max_age).include?(age)

    end
  end

  # def validate_age
  #   age = self.member_dependent.age

  #   if age < self.agreement_benefit.min_age || age > self.agreement_benefit.max_age
  #     errors.add(:age, "must be between #{self.agreement_benefit.min_age.to_i} and #{self.agreement_benefit.max_age.to_i}. Dependent's age is #{age}")
  #   end
  # end

  def update_insurance_status(status)
    self.update(insurance_status: status)
  end
end
