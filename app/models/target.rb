class Target < ApplicationRecord
  validates_presence_of :amount

  belongs_to :agent
  belongs_to :plan
  belongs_to :geo_region
  belongs_to :territory
  belongs_to :fiscal_year
end
