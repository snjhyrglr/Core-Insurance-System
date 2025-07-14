class Employee < ApplicationRecord
  mount_uploader :report, ReportUploader

  belongs_to :department
  belongs_to :branch

  has_many :employee_teams #to address multiple team for admin_marketing
  has_many :teams, through: :employee_teams #to address multiple team for admin_marketing
  has_one :emp_approver
  has_one :user, as: :userable, dependent: :destroy
  # has_many :users, as: :userable, dependent: :destroy
  has_many :emp_agreements
  has_many :agreements, through: :emp_agreements
  has_many :notifications, as: :notifiable, dependent: :destroy
  has_many :treasury_cashier_entries
  has_many :vouchers, class_name: "Accounting::Voucher"
  has_many :processor_pcs, class_name: "ProcessCoverage", foreign_key: 'processor_id'
  has_many :approver_pcs, class_name: "ProcessCoverage", foreign_key: 'approver_id'
  has_many :business_checks, class_name: "Treasury::BusinessCheck", foreign_key: 'employee_id'
  has_many :batches, as: :creator
  has_many :batches, as: :editor
  has_many :lppi_proposals, as: :creator
  has_many :lppi_proposals, as: :editor

  has_many :coverage_notifications, as: :creator

  has_many :group_proposals, as: :creator
  has_many :batch_remarks, as: :user
  has_one :territory, as: :coso

  validates_presence_of :last_name, :first_name, :department_id, :designation
  # has_one :member_import_tracker, as: :trackable, dependent: :destroy

  accepts_nested_attributes_for :user

  # enum branch: { head_office: 0, cagayan_de_oro: 1, iloilo: 2, davao: 3}

  alias_attribute :signed_fullname, :get_fullname

  scope :analysts, -> { joins(:user).where(department_id: [17, 23, 21, 20], user: { rank: 1 }) }
  scope :heads, -> { joins(:user).where(department_id: 17, user: { rank: 2 }) }
  scope :approvers, -> { where(id: [107, 54, 144, 29, 26]) }

  def self.get_coso
    joins(:user).where(user: { rank: :senior_officer })
  end

  def self.get_analysts(current_user)
    # if current_user.head? || current_user.branch_head?
    #   includes(:user).where(user: { rank: 1 }).where(branch_id: current_user.userable.branch.id, department_id: [17, 23, 21, 20])
    # elsif current_user.life_ops_head? || current_user.senior_officer?
    #   includes(:user).where(user: { rank: 1 }).where(branch_id: current_user.userable.branch.territory.branches.pluck(:id), department_id: [17, 23, 21, 20])
    # end

    if current_user.life_ops_head? || current_user.senior_officer?
      includes(:user).where(user: { rank: 1 }).where(branch_id: current_user.userable.branch.territory.branches.pluck(:id), department_id: [17, 23, 21, 20])
    else
      includes(:user).where(user: { rank: 1 }).where(branch_id: current_user.userable.branch.id, department_id: [17, 23, 21, 20])
    end
  end

  def to_s
    get_fullname
  end

  def get_fullname
    if first_name.present?
      "#{first_name} #{middle_name[0]} #{last_name}".titleize
    else
      "#{last_name}".titleize
    end
  end

  def heads_team
    if user.head?
      teams.first
    end
  end

  def get_approver
    teams.first.employee_teams.find_by(head: true).employee
  end

  def initials_name
    if first_name.present?
      "#{first_name[0]}#{middle_name[0]&.upcase} #{last_name.titleize}"
    else
      "#{last_name.titleize}"
    end
  end

  def und_auth_amount
    u_level = user.user_levels.left_joins(:authority_level).find_by(user_levels: { active: true}, authority_level: { entry_type: :underwriting})
    if u_level.present?
      u_level.authority_level.maxAmount.to_s.to_f
    else
      0
    end
  end

  # def signed_fullname
  #   if first_name.present?
  #     "#{first_name} #{middle_name[0]} #{last_name}".titleize
  #   else
  #     "#{last_name}".titleize
  #   end
  # end

  def get_team_members
    ids = teams.first.employee_teams.where.not(head: true).pluck(:employee_id)
    Employee.where(id: ids)
  end

  def emp_email
    "#{get_fullname} - #{user&.email}"
  end

  def delete_uploaded_report
    if self.report.identifier.present?
      # Delete the file using CarrierWave
      self.update!(remove_report: true)
    end
  end

  def get_for_process_count
    processor_pcs.where(status: :for_process).count
  end

  def get_approved_count
    processor_pcs.where(status: :approved).count
  end

  def get_process_coverages(type, date_from, date_to)
    date_from = Date.strptime(date_from, "%m-%d-%Y")
    date_to = Date.strptime(date_to, "%m-%d-%Y")

    case type
    when 0 # ALL status
      processor_pcs.where(created_at: date_from..date_to).order(:created_at)
    when 1 # UNPROCESSED
      processor_pcs.where(status: :for_process, created_at: date_from..date_to).order(:created_at)
    when 2 # PROCESSED
      processor_pcs.where(status: [:approved, :denied], created_at: date_from..date_to).order(:created_at)
    end
  end

  def get_pc_received
    processor_pcs.where(status: :for_process)
  end

  def get_pc_processed
    processor_pcs.where(status: [:approved, :denied, :for_head_approval])
  end

  def self.ransackable_attributes(auth_object = nil)
    ["first_name", "last_name"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["user", "department"]
  end

  def self.create_emp(params)
    # binding.pry
    find_or_initialize_by(employee_number: params[:employee_number])
  end
end
