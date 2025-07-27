class Cooperative < ApplicationRecord
  include MeiliSearch::Rails
  extend Pagy::Meilisearch
  ActiveRecord_Relation.include Pagy::Meilisearch

  validates :name, presence: true
  validates :registration_number, uniqueness: true, allow_nil: true, allow_blank: true

  after_commit :reindex_cashier_entries
  before_save :upcase_name

  meilisearch do
    attribute :id, :name, :registration_number, :old_code
    attribute :address do
      get_address
    end
    attribute :coop_type_name do
      coop_type&.name
    end
    attribute :geo_region_name do
      geo_region&.name
    end
    attribute :geo_province_name do
      geo_province&.name
    end
    attribute :geo_municipality_name do
      geo_municipality&.name
    end
    attribute :geo_barangay_name do
      geo_barangay&.name
    end

    searchable_attributes [:id, :name, :registration_number, :old_code, :address]
    filterable_attributes [:id, :coop_type_name, :geo_region_name, :geo_province_name, :geo_municipality_name, :geo_barangay_name]
    sortable_attributes [:id, :name, :registration_number, :created_at, :updated_at]
  end

  scope :meilisearch_import, -> { includes(:coop_type, :geo_region, :geo_province, :geo_municipality, :geo_barangay) }

  has_many :payees, dependent: :destroy
  has_many :coop_users, dependent: :destroy
  has_many :coop_branches, dependent: :destroy
  has_many :coop_banks, dependent: :destroy
  has_many :treasury_accounts, through: :coop_banks

  has_many :coop_members, dependent: :destroy
  has_many :members, through: :coop_members
  has_many :loan_batches, class_name: 'LoanInsurance::Batch', through: :coop_members

  has_many :agreements, dependent: :destroy
  has_many :agents, through: :agreements
  has_many :plans, through: :agreements, dependent: :destroy
  # has_many :agreements
  has_many :group_remits, through: :agreements
  has_many :batches_through_members, through: :coop_members
  has_many :batches, through: :group_remits
  has_many :process_claims, class_name: 'Claims::ProcessClaim', dependent: :destroy
  has_many :claim_coverages, through: :process_claims
  has_many :denied_enrollees, dependent: :destroy
  has_many :notifications, as: :notifiable, dependent: :destroy

  has_many :check_vouchers, as: :payable, class_name: 'Accounting::Check'
  has_many :cashier_entries, as: :entriable, class_name: 'Treasury::CashierEntry'
  has_many :loans, class_name: 'LoanInsurance::Loan'
  belongs_to :creator, class_name: 'User', foreign_key: 'creator_id', optional: true
  belongs_to :coop_type, optional: true
  belongs_to :geo_region
  has_one :branch, through: :geo_region
  # belongs_to :branch, optional: true
  belongs_to :geo_province, optional: true
  belongs_to :geo_municipality, optional: true
  belongs_to :geo_barangay, optional: true


  has_many :coverage_notifications

  CATEGORIES = ['Primary', 'Secondary', 'Special', 'Tertiary']
  ASSETSIZES = ['Large', 'Medium', 'Micro', 'Small']

  NET_UNUSED = [22, 4744, 19886, 4749, 4992, 24293, 13, 18868, 7430, 5933, 5996]

  scope :with_agreements_per_territory, -> (current_user) {
    base_query = includes(agreements: :team).references(:agreements, :teams)

    case current_user.userable.department_id
      when 30 then base_query.where(teams: { name: ['Underwriting Life - Quezon City', 'Underwriting Life - North Luzon'] })
      when 31 then base_query.where(teams: { name: 'Underwriting Life - Iloilo' })
      when 32 then base_query.where(teams: { name: ['Underwriting Life - Davao', 'Underwriting Life - Cagayan de Oro'] })
    end
  }
  def self.with_agent_totals(agent_id)
    joins(:coop_members)
      .joins("INNER JOIN batches ON batches.coop_member_id = coop_members.id")
      .joins("INNER JOIN agreements ON agreements.cooperative_id = cooperatives.id")
      .joins("INNER JOIN agents ON agreements.agent_id = agents.id")
      .where(agreements: { agent_id: agent_id })  # Filters by agent_id
      .select(
        "cooperatives.id AS cooperative_id,
         cooperatives.name AS cooperative_name,
         agents.id AS agent_id,
         agents.name AS agent_name,
         COALESCE(SUM(batches.coop_sf_amount), 0) AS total_coop_sf_amount,
         COALESCE(SUM(batches.agent_sf_amount), 0) AS total_agent_sf_amount"
      )
      .group("cooperatives.id, cooperatives.name, agents.id, agents.name")
      .order("cooperatives.id ASC, total_coop_sf_amount DESC")
  end

  def self.total_agent_commission(agent_id)
    with_agent_totals(agent_id).sum(&:total_agent_sf_amount)
  end

  def self.for_agent(agent)
    coop_ids = agent.agreements.pluck(:cooperative_id).uniq
    where(id: coop_ids)
  end


  def get_claims_per_benefit
    process_claims.includes(claim_benefits: :benefit).where(claim_filed: :true).group(:name).sum(:amount).to_a
  end

  def get_age_demo(type)
    case type
    when 'regular'
      eighteen_years_ago = 18.years.ago.to_date - 1.day
      sixty_five_years_ago = 65.years.ago.to_date - 1.day
      members.where(birth_date: ..eighteen_years_ago).where(birth_date: sixty_five_years_ago..).count
    when 'overage'
      overage_ago = 66.years.ago.to_date
      members.where(birth_date: ..overage_ago).count
    when '66'
      age1 = 66.years.ago.to_date - 1.day
      age2 = 70.years.ago.to_date - 1.day
      members.where(birth_date: ..age1).where(birth_date: age2..).count
    when '71'
      age1 = 71.years.ago.to_date - 1.day
      age2 = 75.years.ago.to_date - 1.day
      members.where(birth_date: ..age1).where(birth_date: age2..).count
    when '76'
      age1 = 75.years.ago.to_date - 1.day
      age2 = 80.years.ago.to_date - 1.day
      members.where(birth_date: ..age1).where(birth_date: age2..).count
    when '81'
      age1 = 81.years.ago.to_date - 1.day
      age2 = 85.years.ago.to_date - 1.day
      members.where(birth_date: ..age1).where(birth_date: age2..).count
    end
  end

  def get_job_demo
    members.group(:occupation).count.to_a
  end

  def to_s
    name
  end

  def coop_dropdown
    # "#{name} - #{get_address}"
    "#{name}}"
  end

  def get_address
    # unless geo_province_id.nil? && geo_municipality_id.nil? && geo_barangay_id.nil?
    #   "#{street}, #{geo_municipality.name}, #{geo_province.name}, #{geo_region.name}"
    # end
    # street = self.street if !self.street.blank?
    [street, geo_barangay&.name, geo_municipality&.name, geo_province&.name, geo_region&.name].compact.join(', ')
  end

  def unselected_coop_members(ids)
    coop_members.where.not(id: ids)
  end

  def get_fulladdress
    [street, geo_barangay, geo_municipality, geo_province].compact.join(', ')
  end

  def coop_member_details
    coop_members.includes(:member).order('members.last_name')
  end

  def filtered_agreements(filter)
    agreements.with_moa_like(filter).includes({anniversaries: :group_remits}, :agent, :group_remits).order(updated_at: :desc)
  end

  def policyholder_name
    name
  end

  def self.find_coop(coop_id, old_code, cooperatives)
    coop = cooperatives[coop_id]
    unless coop
      puts "WARNING: No cooperative found for ID: #{coop_id}, old_code: #{old_code}"
      return nil
    end
    coop
  end

  private

  def upcase_name
    self.name = name.upcase if name.present?
  end

  def self.ransackable_attributes(auth_object = nil)
    ['name', 'registration_number', 'old_code']
  end

  def self.ransackable_associations(auth_object = nil)
    ['vouchers', 'agreements']
  end

  def reindex_cashier_entries
    cashier_entries.find_each(&:index!)
  end
end
