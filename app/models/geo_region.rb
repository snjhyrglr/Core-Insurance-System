class GeoRegion < ApplicationRecord
  has_many :geo_provinces
  belongs_to :branch
  
  def to_s
    name
  end

end
