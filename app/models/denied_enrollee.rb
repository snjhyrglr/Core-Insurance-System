class DeniedEnrollee < ApplicationRecord
  belongs_to :cooperative

  enum concern_type: { invalid_details: 0, no_branch: 1 }

  def name
    "#{last_name}, #{first_name} #{middle_name}"
  end
end
