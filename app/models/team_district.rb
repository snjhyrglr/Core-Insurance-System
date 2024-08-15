class TeamDistrict < ApplicationRecord
  belongs_to :team
  belongs_to :cooperative
  belongs_to :coop_branch
end
