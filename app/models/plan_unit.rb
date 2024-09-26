class PlanUnit < ApplicationRecord
  belongs_to :plan
  has_many :unit_benefits
  has_many :benefits, through: :unit_benefits
  accepts_nested_attributes_for :unit_benefits, reject_if: :all_blank, allow_destroy: true


  def self.get_units(plan=nil, availed_ids=nil)
    where(plan_id: Plan.find_by(acronym: plan).id).where.not(id: availed_ids)
  end

end
