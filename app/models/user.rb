class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :lockable, :timeoutable, :trackable and :omniauthable, :confirmable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :trackable

  validate :password_complexity

  # belongs_to :coop_user, optional: true
  belongs_to :userable, polymorphic: true
  has_many :user_levels
  
  has_many :authority_levels, through: :user_levels
  has_many :dependent_remarks
  has_many :transmittals
  has_many :remarks, dependent: :destroy
  has_one :progress_tracker, as: :trackable, dependent: :destroy
  has_many :claim_remarks
  # has_many :process_claims
  has_many :read_messages
  has_many :read_messages, through: :read_messages, source: :claim_remark
  has_many :batch_remarks, as: :user
  has_many :created_agreements, class_name: 'Agreement', foreign_key: 'creator_id'
  has_many :edited_agreements, class_name: 'Agreement', foreign_key: 'editor_id'
  has_many :reports

  # has_many :employee_teams
  # accepts_nested_attributes_for :ff
  delegate :initials_name, to: :userable

  enum rank: {
    rank_and_file: 0,
    analyst: 1,
    head: 2,
    senior_officer: 3,
    medical_director: 4,
    branch_head: 5,
    life_ops_head: 6
  }

  attribute :admin, :boolean, default: false
  attribute :approved, :boolean, default: false

  RANKS = [['Analyst', 1], ['Head', 2], ['Senior Officer', 3], ['Medical Director', 4], ['Branch Head', 5], ["Life Ops Head", 6]]

  def unread_messages
    case userable_type
    when 'Employee'
      Claims::ClaimRemark.left_outer_joins(:read_messages)
           .where(coop: 1, read_messages: { id: nil })
    #  .or(Claims::ClaimRemark.left_outer_joins(:read_messages)
    #             .where.not(read_messages: { user_id: id }))
    when 'CoopUser'
      Claims::ClaimRemark.left_outer_joins(:read_messages)
           .where(coop: 1, read_messages: { id: self.id })
    end
  end

  def self.ransackable_attributes(auth_object = nil)
    ['userable', 'agreement_benefit_id', 'agreement_id', 'approval', 'cause_id', 'claim_filed', 'claim_route', 'claim_type_id', 'claim_type_nature_id', 'claimant_contact_no', 'claimant_email',
'claimant_name', 'coop_member_id', 'cooperative_id', 'created_at', 'date_file', 'date_incident', 'entry_type', 'id', 'payment', 'payout_type', 'processing', 'relationship', 'status', 'updated_at']
  end

  def self.ransackable_associations(auth_object = nil)
    ['userable']
  end

  def to_s
    userable.to_s
  end

  def user_id
    id
  end

  def get_fullname
    self.userable.last_name + ', ' + self.userable.first_name
  end

  # Override Devise method to prevent login if not approved
  def active_for_authentication?
    super && approved?
  end
  def is_branch_head?
    userable_type == 'Employee' && userable.department_id == 16
  end
  def is_coso?
    userable_type == 'Employee' && (userable.department_id == 13 || userable.department_id == 32)
  end

  def is_accountant?
    userable_type == 'Employee' && userable.department_id == 11
  end

  def is_employee?
    userable_type == 'Employee'
  end

  def is_agent?
    userable_type == 'Agent'
  end

  def is_admin_marketing?
    userable_type == 'Employee' && userable.department_id == 28
  end

  def is_treasurer?
    userable_type == 'Employee' && userable.department_id == 26
  end

  def is_mis?
    userable_type == 'Employee' && (userable.department_id == 22 || userable.department_id == 15)
  end

  def is_claims?
    userable_type == 'Employee' && userable.department_id == 19
  end
  def is_csa?
    userable_type == 'Employee' && userable.department_id == 22
  end
  def is_und?
    userable_type == 'Employee' && userable.department_id == 17
  end

  def is_auditor?
    userable_type == 'Employee' && userable.department_id == 27
  end

  def is_coop_user?
    userable_type == 'CoopUser'
  end

  def admin_marketing?
    userable_type == 'Employee' && userable.department_id == 28
  end

  def self.get_encoder(id)
    find(id).userable
  end

  def get_und_authority_level
    user_levels.includes(:authority_level).find_by(authority_level: { entry_type: :underwriting }, active: true)&.authority_level&.maxAmount
  end

  def get_claims_authority_level
    user_levels.includes(:authority_level).find_by(authority_level: { entry_type: :claim }, active: true)&.authority_level&.maxAmount
  end

  def get_claims_authority_level_only
    user_levels.includes(:authority_level).find_by(authority_level: { entry_type: :claim }, active: true)&.authority_level
  end

  def name_email_placeholder
    "#{userable} - #{email}"
  end

  private

  def password_complexity
    return if password.blank?

    unless password.match?(/\d/)
      errors.add :password, 'at least one digit'
    end

    unless password.match?(/[a-z]/)
      errors.add :password, 'at least one lowercase letter'
    end

    unless password.match?(/[A-Z]/)
      errors.add :password, 'at least one uppercase letter'
    end

    unless password.match?(/[[:^alnum:]]/)
      errors.add :password, 'at least one special character'
    end
  end


end
