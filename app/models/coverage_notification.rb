class CoverageNotification < ApplicationRecord
  belongs_to :coverageable, polymorphic: true
  belongs_to :creator, polymorphic: true, optional: true
  belongs_to :cooperative, optional: true
  
end
