class Territory < ApplicationRecord
    has_many :branches
    has_many :geo_regions, through: :branches, source: "geo_region"
    belongs_to :coso, class_name: "Employee", optional: true

    def to_s
        name
    end
end
