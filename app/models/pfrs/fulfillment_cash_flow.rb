class Pfrs::FulfillmentCashFlow < ApplicationRecord
  belongs_to :insurance_contract, class_name: "Pfrs::InsuranceContract", foreign_key: "insurance_contract_id"
end
