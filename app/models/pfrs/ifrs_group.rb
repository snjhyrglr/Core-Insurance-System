class Pfrs::IfrsGroup < ApplicationRecord
  enum pfrs_type: {
         bba: 0,
         paa: 1,
       }
end
