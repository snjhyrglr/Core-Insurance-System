class CoopInputStatus < ApplicationRecord
  belongs_to :group_remit
  belongs_to :cooperative

  belongs_to :coop_branch

  enum status: { pending: 0, saved: 1 }


  def branch_status_for(coop_branch_id)
    coop_input_statuses.find_by(coop_branch_id: coop_branch_id)&.status || "N/A"
  end


end
