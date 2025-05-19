class Territory < ApplicationRecord
    has_many :branches
    has_many :geo_regions, through: :branches
    has_many :cooperatives, through: :geo_regions
    has_many :coop_members, through: :cooperatives
    has_many :coop_users, through: :cooperatives
    has_many :agreements, through: :cooperatives
    has_many :agents, through: :agreements
    belongs_to :coso, class_name: "Employee", optional: true

    def to_s
        name
    end
end
