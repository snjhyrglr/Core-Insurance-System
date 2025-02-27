class CoverageNotification < ApplicationRecord
  belongs_to :coverageable, polymorphic: true
  belongs_to :creator, polymorphic: true, optional: true
  belongs_to :cooperative, optional: true
  

  enum type: {
    substandard: 0,
    fme: 1
  } 
end
