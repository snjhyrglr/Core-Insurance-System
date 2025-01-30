class DeniedMember < ApplicationRecord
  belongs_to :group_remit, optional: true
  belongs_to :agreement, optional: true
end
