class CoopInputStatus < ApplicationRecord
  belongs_to :group_remit
  belongs_to :cooperative

  belongs_to :coop_branch

  enum status: { pending: 0, saved: 1 }
end
