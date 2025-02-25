class Pfrs::DiscountRate < ApplicationRecord
    validates :year, presence: true, uniqueness: true
    validates :rate, numericality: { greater_than_or_equal_to: 0 }
end
