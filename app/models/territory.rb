class Territory < ApplicationRecord
    has_many :branches
    belongs_to :coso, class_name: "Employee", optional: true

    def to_s 
        name
    end
end
