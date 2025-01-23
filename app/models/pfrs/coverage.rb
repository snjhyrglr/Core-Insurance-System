class Pfrs::Coverage < ApplicationRecord
  belongs_to :batchable, polymorphic: true
  belongs_to :pfrs_group, class_name: "Pfrs::IfrsGroup", foreign_key: "pfrs_ifrs_group_id"

  enum pfrs_type: {
         bba: 0,
         paa: 1,
       }
end
