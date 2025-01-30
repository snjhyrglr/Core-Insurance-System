class AgreementsCoopMember < ApplicationRecord
  belongs_to :agreement
  belongs_to :coop_member

  def self.ransackable_attributes(auth_object = nil)
    [ "coop_member_id" ]
  end

  def self.ransackable_associations(auth_object = nil)
    ["coop_member"]
  end
end
