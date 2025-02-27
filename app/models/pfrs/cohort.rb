class Pfrs::Cohort < ApplicationRecord
    # has_many :insurance_contracts, class_name: "Pfrs::InsuranceContract"
    has_many :insurance_contracts, class_name: "Pfrs::InsuranceContract", foreign_key: "pfrs_cohort_id"

    enum profitability_group: {
        onerous: 0,
        profitable: 1,
        other: 2
    }

    def to_s 
        self.year & "-" & self.profitability_group
    end
end
