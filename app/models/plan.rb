class Plan < ApplicationRecord
  validates_presence_of :name


  before_save :format_name

  has_many :agreement_benefits
  has_many :targets

  GROUP_PLANS = Plan.where(acronym: ['SIP', 'SII', 'GBLISS', 'KOOPamilya']).to_a
  GROUP_PLANS_ACRONYMS = ['SIP', 'GBLISS', 'KOOPamilya', 'YES', 'GYRT', 'GYRTF', 'GYRTBR', 'GYRTFR', 'I-CARD']
  # FOR_LPPI_GYRT = Plan.where()

  enum plan_type: {
    rated: 0,
    gyrt: 1,
    other_plan: 2
  }

  enum category: {
    life: 0,
    non_life: 1
  }

  scope :micro_plans , -> { where(micro: true) }

  def to_s
    name
  end

  def format_name
    self.name = self.name.upcase
  end
end
