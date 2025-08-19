class CoopMember < ApplicationRecord
  before_save :set_full_name

  # validates_presence_of :coop_branch_id, :cooperative_id
  validates_presence_of :cooperative_id

  scope :approved_members, -> (approved_batches) {
    joins(:batches)
    .where(batches: { id: approved_batches })
    .distinct.pluck(:id)
  }

  scope :with_coverages, -> (agreement) {
    batch_remits = agreement.group_remits.where(type: 'BatchRemit')
    covered_members = []

    batch_remits.map do |remit|
      covered_members << CoopMember.joins(:batches)
                                   .where(batches: { id: remit.batches })
                                   .distinct
    end

    covered_members
  }

  delegate :age, to: :member

  belongs_to :cooperative
  belongs_to :coop_branch, optional: true
  belongs_to :member
  has_many :loan_batches, class_name: "LoanInsurance::Batch", foreign_key: "coop_member_id", dependent: :destroy
  has_many :batch_remarks, through: :loan_batches
  has_many :batch_health_decs, through: :loan_batches
  has_many :batches, dependent: :destroy
  has_many :batch_remits, through: :batches
  has_many :agreements_coop_members
  has_many :agreements, through: :agreements_coop_members
  # has_many :process_claims, class_name: "Claims::ProcessClaim"
  has_many :process_claims, as: :insurable, class_name: "Claims::ProcessClaim"

  enum import_type: { manual: 0, import: 1, migrate: 2 }

  def self.ransackable_attributes(auth_object = nil)
    ["coop_branch_id", "cooperative_id", "created_at", "deceased", "full_name", "id", "member_id", "membership_date", "old_mem_code", "transferred", "updated_at"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["process_claims"]
  end

  def to_s
    full_name.present? ? "#{full_name.titleize}" : "#{member.last_name}, #{member.first_name} #{member.middle_name}"
  end

  def get_fullname
    last = member&.last_name.to_s
    first = member&.first_name.to_s
    middle = member&.middle_name.to_s
    suffix = member&.suffix.to_s
    "#{last}, #{first} #{middle} #{suffix}" .strip
  end

  def set_full_name
    self.full_name = "#{member.last_name}, #{member.first_name} #{member.middle_name}"
  end


  def birthdate
    self.member.birth_date
  end

  def for_correction
    joins(batches)
  end

  def active_loans(group_remit, loan_type = nil)
    unused_ids = group_remit.batches.pluck(:unused_loan_id).compact
    active_loans = self.loan_batches.joins(:group_remit)
                        .where(group_remit: { status: :paid })
                        .where(insurance_status: [:approved, :with_discrepancy, :reconsidered])
                        # .where.not(status: [:expired, :terminated])
                        .where.not(status: :terminated)
                        .where.not(group_remit: group_remit)
                        .where.not(id: unused_ids)

    if loan_type.present?
      active_loans = active_loans.where(loan: loan_type)
    else
      active_loans
    end
  end

  def loans
    LoanInsurance::Batch.where(coop_member_id: self).order(created_at: :desc)
  end

  def check_5m_coverages
    (aggregate_loan.sum(:loan_amount) - 550000) >= 5000000 ? true : false
  end

  def aggregate_loan
    loan_batches.where(expiry_date: loans_latest_effectivity..).where(insurance_status: [:approved, :pending, :for_review])
  end

  def loans_latest_effectivity
    loans.maximum(:effectivity_date)
  end

  def with_coverages?
    # Retrieve all batches of the coop_member
    member_batches = self.batches
    loan_batches = self.loan_batches

    # Retrieve all group_remits associated with the member_batches
    group_remits = GroupRemit.joins(:batches).where(batches: { id: member_batches })
    loan_remits =  GroupRemit.joins(:loan_batches).where(loan_batches: { id: loan_batches })
    paid_group_remits = group_remits + loan_remits
    # Filter the group_remits with a status of "paid"
    paid_group_remits.present?
  end

  def get_max_effectivity(ri_start, ri_end)
    dates = loan_batches.where.not(loan_insurance_batches: { status: [:terminated, :expired] }).where("(loan_insurance_batches.effectivity_date <= ? and loan_insurance_batches.expiry_date >= ?) OR (loan_insurance_batches.effectivity_date <= ? and loan_insurance_batches.expiry_date >= ?)", ri_start, ri_start, ri_end, ri_end).pluck(:effectivity_date)
    dates.max
  end

  def get_ri_batches(ri_start, ri_end)
    loan_batches.where.not(loan_insurance_batches: { status: [:terminated, :expired] }).where("(loan_insurance_batches.effectivity_date <= ? and loan_insurance_batches.expiry_date >= ?) OR (loan_insurance_batches.effectivity_date <= ? and loan_insurance_batches.expiry_date >= ?)", ri_start, ri_start, ri_end, ri_end)
  end

  def self.find_or_create_coop_member(cooperative, coop_branch, member, old_mem_code, creator, coop_members)
    key = "#{cooperative.id}_#{member.id}"
    return coop_members[key] if coop_members[key]

    coop_member = find_or_create_by!(
      cooperative: cooperative,
      member: member
    ) do |cm|
      cm.coop_branch = coop_branch
      cm.created_by = creator.user
      cm.creator_type = "User"
      cm.import_type = :migrate
    end

    coop_members[key] = coop_member
  end
end
