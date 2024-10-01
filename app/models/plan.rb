class Plan < ApplicationRecord
  validates_presence_of :name

  has_many :agreement_benefits

  GROUP_PLANS = Plan.where(acronym: ["SIP", "SII", "GBLISS", "KOOPamilya"]).to_a

  def to_s
    name
  end

  def self.micro_plans
    where(micro: true)
  end

  enum plan_type: {
    rated: 0,
    gyrt: 1,
    other_plant: 2
  }
end
