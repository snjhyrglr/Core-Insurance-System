class Agent < ApplicationRecord
  validates_presence_of :first_name, :last_name
  before_validation :uppercase_fields

  belongs_to :agent_group, optional: true
  belongs_to :csa, class_name: 'Employee', foreign_key: 'csa_id', optional: true
  # belongs_to :group_proposal

  has_one :user, as: :userable, dependent: :destroy
  has_many :agreements
  has_many :targets
  has_many :group_remits, through: :agreements
  has_many :cooperatives, through: :agreements
  has_many :group_proposals, as: :creator
  has_many :cashier_entries, class_name: "Treasury::CashierEntry"
  has_many :lppi_proposals, as: :creator
  has_many :lppi_proposals, as: :editor

  accepts_nested_attributes_for :user

  def to_s
    # test = 5
    full_name.present? ? full_name.upcase : "#{last_name}, #{first_name}".upcase
  end

  def get_fullname
    "#{last_name}, #{first_name} #{middle_name}"
  end

  def signed_name
    "#{first_name} #{last_name}".upcase
  end

  def self.territory_agents(current_user)
    where(id: Target.where(territory: current_user.userable.branch.territory).distinct.pluck(:agent_id))
  end

  private

  def uppercase_fields
    self.last_name = self.last_name ? self.last_name.squish.upcase : ''
    self.first_name = self.first_name ? self.first_name.squish.upcase : ''
    self.middle_name = self.middle_name ? self.middle_name.squish.upcase : ''
  end
end
