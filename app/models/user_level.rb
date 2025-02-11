class UserLevel < ApplicationRecord
  belongs_to :user
  has_one :employee, through: :user, source: :userable, source_type: 'Employee'
  has_one :branch, through: :employee
  belongs_to :authority_level
end
