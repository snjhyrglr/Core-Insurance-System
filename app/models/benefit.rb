class Benefit < ApplicationRecord
  before_save :remove_whitespace

  belongs_to :claim_type, class_name: "Claims::ClaimType", foreign_key: "claim_type_id"
  has_many :product_benefits
  has_many :unit_benefits
  has_many :plan_units, through: :unit_benefits

  enum benefit_type: {
    life: 0,
    add: 1,
    burial: 2,
    amr: 3
  }

  def to_s
    name
  end

  def remove_whitespace
    self.name = self.name.strip
  end
end
