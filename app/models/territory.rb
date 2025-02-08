class Territory < ApplicationRecord
    has_many :branches

    def to_s 
        name
    end
end
