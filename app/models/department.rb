class Department < ApplicationRecord
  has_many :employees

  def to_s
    name
  end

  def self.ransackable_attributes(auth_object = nil)
    ["name", "description"]
  end

end
