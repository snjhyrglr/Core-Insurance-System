class PlanUnit < ApplicationRecord
  belongs_to :plan
  has_many :unit_benefits
  has_many :benefits, through: :unit_benefits
  accepts_nested_attributes_for :unit_benefits, reject_if: :all_blank, allow_destroy: true


  def self.get_units(agreement=nil, availed_ids=nil)
    plan = agreement.plan.acronym
    # if agreement.agreement_benefits.present?
      # where(plan_id: Plan.find_by(acronym: plan).id).where.not(id: availed_ids)
    # else
    where(plan_id: Plan.find_by(acronym: plan))
  end

end
