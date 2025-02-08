class DeniedMember < ApplicationRecord
  belongs_to :group_remit, optional: true
  belongs_to :agreement, optional: true

  def name
    "#{last_name}, #{first_name} #{middle_name}"
  end
end
