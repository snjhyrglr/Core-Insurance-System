class Territory < ApplicationRecord
  has_many :branches
  has_many :geo_regions, through: :branches, source: "geo_region"
  belongs_to :coso, class_name: "Employee", optional: true

  def to_s
    name
  end

  def coso_und_amount
    auth_level = coso.user.user_levels.left_joins(:authority_level).find_by(user_levels: { active: true}, authority_level: { entry_type: :underwriting})
    if auth_level.present?
      auth_level.authority_level.maxAmount.to_s.to_f
    else
      0
    end
  end
end
