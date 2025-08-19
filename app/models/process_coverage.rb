class ProcessCoverage < ApplicationRecord
  include MeiliSearch::Rails
  extend Pagy::Meilisearch
  ActiveRecord_Relation.include Pagy::Meilisearch

  meilisearch do
    attribute :id
    
    attribute :group_remit do
      self.group_remit.name
    end

    attribute :reference_receipt do
      self.group_remit&.reference_receipts&.map { |r| r.ref_no }
    end

    attribute :cooperative do
      self.group_remit.agreement.cooperative.name
    end

    attribute :plan do
      self.group_remit.agreement.plan.name
    end

    attribute :agent do
      self.group_remit.agreement&.agent&.get_fullname
    end

    attribute :processor do
      self.processor&.get_fullname
    end

    attribute :member_first_names do
      group_remit&.batches&.map { |b| b.coop_member&.member&.first_name }
    end

    attribute :member_last_names do
      group_remit&.batches&.map { |b| b.coop_member&.member&.last_name }
    end

    # Add more searchable attributes
    attribute :group_remit_description do
      self.group_remit.description
    end

    attribute :agreement_moa_no do
      self.group_remit.agreement.moa_no
    end

    attribute :agreement_description do
      self.group_remit.agreement.description
    end

    attribute :cooperative_acronym do
      self.group_remit.agreement.cooperative.acronym
    end

    attribute :plan_acronym do
      self.group_remit.agreement.plan.acronym
    end

    attribute :official_receipt do
      self.group_remit.official_receipt
    end

    attribute :agent_first_name do
      self.group_remit.agreement&.agent&.first_name
    end

    attribute :agent_last_name do
      self.group_remit.agreement&.agent&.last_name
    end

    # Add filterable attributes
    attribute :processor_id do
      self.processor_id
    end

    attribute :status do
      self.status
    end

    attribute :branch_id do
      self.branch_id
    end

    attribute :territory_id do
      self.branch&.territory_id
    end

    # Configure searchable attributes
    searchable_attributes [:id, :group_remit, :cooperative, :plan, :agent, :member_first_names, :member_last_names,
                          :group_remit_description, :agreement_moa_no, :agreement_description,
                          :cooperative_acronym, :plan_acronym, :official_receipt, :agent_first_name, :agent_last_name, :reference_receipt]

    # Configure filterable attributes
    filterable_attributes [:processor_id, :status, :branch_id, :territory_id]

    # Configure sortable attributes
    sortable_attributes [:created_at, :updated_at]

    # Configure ranking rules
    ranking_rules ['sort', 'words', 'proximity', 'attribute', 'typo', 'exactness']
  end

  include NotificationHelper

  attr_accessor :premium, :loan_amount, :payment_type, :particulars, :adjust

  belongs_to :group_remit, optional: true
  belongs_to :agent, optional: true
  
  belongs_to :processor, class_name: "Employee", optional: true
  belongs_to :approver, class_name: "Employee", optional: true
  belongs_to :team, optional: true
  belongs_to :branch, optional: true

  belongs_to :who_processed, class_name: "Employee", optional: true
  belongs_to :who_approved, class_name: "Employee", optional: true
  has_many :process_remarks
  has_many :notifications
  has_one :voucher_request, as: :requestable, dependent: :destroy, class_name: "Accounting::VoucherRequest"

  has_many :invoice_requests, as: :invoicable, dependent: :destroy, class_name: "LifeInvoiceRequest"
  has_many :transmittable_ors, as: :transmittable, inverse_of: :transmittable
  has_many :transmittals, through: :transmittable_ors
  has_many :batches, through: :group_remit
  has_many :loan_batches, through: :group_remit, class_name: "LoanInsurance::Batch"
  delegate :cooperative, to: :group_remit

  scope :meilisearch_import, -> {
    includes(:processor, [group_remit: [agreement: [:cooperative, :agent, :plan]]], [group_remit: [batches: [coop_member: :member]]])
  }

  scope :with_pending_members_head, -> (current_user) {
  base_query = includes(:group_remit, :batches, :loan_batches)
    .where(loan_batches: { insurance_status: :pending }, team: current_user.userable.teams)
  }

  scope :with_pending_members_analyst, -> (current_user) {
    base_query = includes(:group_remit, :batches, :loan_batches)
    .where(loan_batches: { insurance_status: :pending }, processor: current_user.userable)
  }

  scope :approved_process_coverage_analyst, -> (current_user) {
    where(status: :approved, processor: current_user.userable)
  }

  scope :denied_process_coverage_analyst, -> (current_user) {
    where(status: :denied, processor: current_user.userable)
  }

  scope :received_team_process_coverages, -> (current_user) {
    # where(status: :for_process, processor: nil, team: current_user.userable.teams)
    includes(:group_remit).where(status: :for_process, processor: nil, branch: current_user.userable.branch).order(created_at: :asc)
  }

  scope :processed_branch_process_coverages, -> (current_user) {
    includes(:group_remit).where(status: [:approved, :denied], branch: current_user.userable.branch).order(created_at: :asc)
  }

  scope :approved_branch_process_coverages, -> (current_user) {
    includes(:group_remit).where(status: :approved, branch: current_user.userable.branch).order(created_at: :asc)
  }

  scope :denied_branch_process_coverages, -> (current_user) {
    includes(:group_remit).where(status: :denied, branch: current_user.userable.branch).order(created_at: :asc)
  }

  scope :received_territory_process_coverages, -> (current_user) {
    # where(status: :for_process, processor: nil, team: current_user.userable.teams)
    includes(:group_remit).where(status: :for_process, processor: nil, branch: current_user.userable.branch.territory.branches.pluck(:id)).order(created_at: :asc)
  }

  scope :get_received_per_territories, -> (current_user) {
    includes(:group_remit).where(status: :for_process, processor: nil, branch_id: current_user.userable.branch.territory.branches.pluck(:id))
  }

  scope :all_territory_received, -> (current_user) {
    includes(:group_remit).where.not(processor: nil, status: :migrated).where(branch_id: current_user.userable.branch.territory.branches.pluck(:id))
  }

  scope :get_approved_per_territories, -> (current_user) {
    includes(:group_remit).where(status: :approved, branch_id: current_user.userable.branch.territory.branches.pluck(:id))
  }

  scope :get_denied_per_territories, -> (current_user) {
    includes(:group_remit).where(status: :denied, branch_id: current_user.userable.branch.territory.branches.pluck(:id))
  }

  scope :selected_team_process_coverage, -> (current_user){
    includes(:group_remit).where(status: :for_process, branch: current_user.userable.branch).where.not(processor: nil).order(created_at: :asc)
  }

  scope :branch_for_reprocess_approval, -> (current_user){
    includes(:group_remit).where(reprocess_status: :reprocess_requested, branch: current_user.userable.branch).order(created_at: :asc)
  }

  scope :territory_for_reprocess_approval, -> (current_user){
  includes(:group_remit).where(reprocess_status: :reprocess_requested, branch_id: current_user.userable.branch.territory.branches.pluck(:id)).order(created_at: :asc)
  }

  scope :for_process_analyst_coverages, -> (current_user) {
    includes(:group_remit).where(status: [:for_process, :pending], processor: current_user.userable)
  }

  scope :other_members_selected, -> (current_user) {
    # where.not(processor: current_user.userable).where(team: current_user.userable.teams)
    where.not(processor: current_user.userable).where(branch: current_user.userable.branch)
  }

  scope :without_branch, -> { where(branch: nil).where.not(status: :migrated) }


  # audited
  # has_associated_audits

  enum reprocess_status: {
    reprocess_requested: 0,
    reprocess_approved: 1,
    reprocess_denied: 2
  }

  enum status: {
    for_process: 0,
    pending: 1,
    approved: 2,
    denied: 3,
    for_head_approval: 4,
    for_vp_approval: 5,
    reconsiderations_processed: 8,
    reassess: 10, # Reaassessment
    migrated: 11
  }

  FILTERED_STATUSES = statuses.select { |key, value| [0, 2, 3, 10].include?(value) }.keys
  STATUSES = [["All", 0], ["FOR PROCESS", 1], ["PROCESSED", 2], ["RECEIVED", 3]]
  PCS = ProcessCoverage.where(status: :approved)

  enum und_route: {
    for_analyst_review: 0,
    for_head_review: 1,
    for_vp_review: 2,
    pc_approved: 3,
    pc_denied: 4,
    pc_reprocessed: 5
  }

  def to_s
    self.group_remit.name
  end

  def for_transmittal
    # "#{group_remit.agreement.plan.acronym}#{id} - #{group_remit.agreement.cooperative}"
    "PS #{self.id} - #{group_remit.name} - #{group_remit.agreement.cooperative}"
  end

  def set_default_attributes
    self.status = :for_process
    # self.approved_count = 0
    # self.approved_total_coverage = 0
    # self.approved_total_prem = 0
    # self.denied_count = 0
    # self.denied_total_coverage = 0
    # self.denied_total_prem = 0

    # self.set_batches_for_review
  end

  def count_members(type)
    case type
    when "denied" then group_remit.batches.where(insurance_status: :denied).count
    when "approved" then group_remit.batches.where(insurance_status: :approved).count
    when "pending" then group_remit.batches.where(insurance_status: :pending).count
    when "for_review" then group_remit.batches.where(insurance_status: :for_review).count
    end
  end

  def get_batch_dep(i_type, type)
    case i_type
      # when 1 then self.group_remit.batches.joins(:batch_dependents).where(batch_dependents: { agreement_benefit: type.id }).count
      # when 1 then self.group_remit.batches.where(agreement_benefit: type.id).count
      # when 2..5 then self.group_remit.batches.where(agreement_benefit: type.id).count
    when 2..5 then self.group_remit.batches.joins(:batch_dependents).where(batch_dependents: { agreement_benefit: type.id }).count
    else
      self.group_remit.batches.where(agreement_benefit: type.id).count
    end
  end

  def count_approved(i_type, type)
    case i_type
    when 2..5 then self.group_remit.batches.joins(:batch_dependents).where(batch_dependents: { agreement_benefit: type.id }, insurance_status: "approved").count
    else
      self.group_remit.batches.where(agreement_benefit: type.id, insurance_status: "approved").count
    end
  end

  def count_denied(i_type, type)
    case i_type
    when 2..5 then self.group_remit.batches.joins(:batch_dependents).where(batch_dependents: { agreement_benefit: type.id }, insurance_status: "denied").count
    else
      self.group_remit.batches.where(agreement_benefit: type.id, insurance_status: "denied").count
    end
  end

  def count_pending(i_type, type)
    case i_type
    when 2..5 then self.group_remit.batches.joins(:batch_dependents).where(batch_dependents: { agreement_benefit: type.id }, insurance_status: "pending").count
    else
      self.group_remit.batches.where(agreement_benefit: type.id, insurance_status: "pending").count
    end
  end

  def get_plan_acronym
    self.group_remit.agreement.plan.acronym
  end

  def get_plan
    self.group_remit.agreement.plan
  end

  def count_regular_batches(age_range)
    self.group_remit.batches.where(age: age_range).count
  end

  def count_overage_batches
    self.group_remit.batches.where(age: 66..).count
  end

  def sum_batches_loan_amount
    self.group_remit.batches.where(insurance_status: :approved).sum(:loan_amount)
  end

  def sum_batches_service_fee
    group_remit.batches.where(insurance_status: :approved).sum(:coop_sf_amount)
  end

  def sum_denied_batches_prem
    group_remit.batches.where(insurance_status: :denied).sum(:premium).to_f
  end

  def sum_denied_batches_sf
    group_remit.batches.where(insurance_status: :denied).sum(:coop_sf_amount).to_f
  end

  def sum_denied_cov(denied_batches)
    case group_remit.type
    when "LoanInsurance::GroupRemit"
      group_remit.batches.where(insurance_status: :denied).sum(:loan_amount)
    else
      ProductBenefit.joins(agreement_benefit: :batches).where("batches.id IN (?)", denied_batches.pluck(:id)).where("product_benefits.benefit_id = ?", 1).sum(:coverage_amount)
    end
  end

  def sum_batches_gross_prem(klass)
    case group_remit.type
    when "LoanInsurance::GroupRemit"
      self.group_remit.batches.where(loan_insurance_batches: {insurance_status: :approved}).sum(:premium).to_d
    else
      self.group_remit.batches.where(batches: {insurance_status: :approved}).sum(:premium).to_d + self.group_remit.batches_dependents_approved_prem.sum(:premium)
    end
  end

  def sum_batches_net_premium # gyrt
    self.group_remit.batches.where(insurance_status: :approved).sum(:premium) - (self.group_remit.batches.where(insurance_status: :approved).sum(:coop_sf_amount))
  end

  def count_batches(status)
    case status
    when "all"
      self.group_remit.batches.count
    when "approved"
      self.group_remit.batches.where(insurance_status: :approved).count
    when "denied"
      self.group_remit.batches.where(insurance_status: :denied).count
    when "pending"
      self.group_remit.batches.where(insurance_status: :pending).count
    when "reconsidered"
      self.group_remit.batches.where(insurance_status: :reconsidered).count
    when "over"
      self.group_remit.batches.where(payment_category: :over_payment).count
    when "under"
      self.group_remit.batches.where(payment_category: :under_payment).count
    end
  end


  def count_batches_denied(klass)
    case klass
    when "LoanInsurance::Batch"
      self.group_remit.batches.where(loan_insurance_batches: { insurance_status: :denied} ).count
    else
      self.group_remit.batches.where(batches: { insurance_status: :denied} ).count
    end
  end

  def count_batches_approved(klass)
    case klass
    when "LoanInsurance::Batch"
      self.group_remit.batches.where(loan_insurance_batches: { insurance_status: :approved} ).count
    else
      self.group_remit.batches.where(batches: { insurance_status: :approved} ).count
    end
  end

  def count_pending_for_review_batches(klass)
    case klass
    when "LoanInsurance::Batch"
      self.group_remit.batches.where(loan_insurance_batches: { insurance_status: [:for_review] }).count
    else
      self.group_remit.batches.where(batches: { insurance_status: [:for_review] }).count
    end
  end

  def count_pending_for_review_dep(klass)
    count = 0
    self.group_remit.batches.each do |batch|
      count += batch.batch_dependents.where(insurance_status: [:for_review, :pending]).count
    end
    return count
  end

  def get_batch_class_name
    self.group_remit.batches.first.class.name
  end

  def get_batches_not_denied
    if group_remit.type == "LoanInsurance::GroupRemit"
      self.group_remit.batches.where.not(insurance_status: :denied).where.not(substandard: true)
    else
      self.group_remit.batches.where.not(insurance_status: :denied)
    end
  end

  def get_or_number
    # self.group_remit.payments.first.nil? ? "-" : self.group_remit.payments.first.entries.first.or_no
    if group_remit&.mis_entry?
      if group_remit&.official_receipt.present?
        group_remit&.official_receipt
      else
        group_remit&.cashier_entries&.posted&.first&.or_no
      end
    else
      # approved_payments = self.group_remit&.payments&.approved
      approved_payments = self.group_remit&.cashier_entries&.posted
      approved_payments&.first&.nil? ? "(No O.R.)" : approved_payments&.first&.or_no
    end
  end

  def get_or_date
    # self.group_remit.payments.first.nil? ? "-" : self.group_remit.payments.first.entries.first.or_date\
    if group_remit&.cashier_entries&.present?
      approved_payments = self.group_remit&.cashier_entries&.posted
      approved_payments&.first&.nil? ? "-" : approved_payments&.first&.or_date
      group_remit.mis_entry? ? (group_remit.or_date.nil? ? approved_payments&.first&.or_date : "-") : approved_payments&.first&.or_date
    else
      if group_remit&.mis_entry?
        if group_remit&.cashier_entries&.present?
          group_remit&.cashier_entries&.first&.or_date
        else
          group_remit&.or_date
        end
      end
    end
  end

  def get_principal_prem
    prem = self.group_remit.batches.where(insurance_status: "approved").sum(:premium)
    coop_sf = self.group_remit.batches.where(insurance_status: "approved").sum(:coop_sf_amount)
    agent_sf = self.group_remit.batches.where(insurance_status: "approved").sum(:agent_sf_amount)

    prem - (coop_sf + agent_sf)
  end

  def get_lppi_effective
    self&.group_remit&.batches&.order(effectivity_date: :asc)&.pluck(:effectivity_date)&.first
  end

  def get_lppi_expiry
    self&.group_remit&.batches&.order(expiry_date: :asc)&.pluck(:expiry_date)&.last
  end
  
  def self.analyst_get_reports(type, date_from, date_to, current_user)
    
    case type
    when 0
      if current_user.branch_head? || current_user.head?
        where(created_at: date_from..date_to, branch_id: current_user.userable.branch.id).order(created_at: :asc)
      elsif current_user.analyst?
        where(created_at: date_from..date_to, processor: current_user.userable).order(created_at: :asc)
      end
    when 1
      where(status: :for_process, created_at: date_from..date_to, processor: current_user.userable).order(created_at: :asc)
    when 2
      where(status: [:approved, :denied], created_at: date_from..date_to).order(created_at: :asc)
    end
  end

  def self.team_process_coverages(team, current_user=nil)
    where(branch: current_user.userable.branch).order(created_at: :desc)
  end

  def self.team_pc_for_approval(team, current_user=nil, territory=nil)
    if territory.nil?
      where(branch: current_user.userable.branch, status: :for_head_approval).order(process_date: :asc)
    else
      if current_user.userable.branch.territory.id == 1
        where(branch_id: current_user.userable.branch.territory.branches.pluck(:id), status: [:for_head_approval, :for_vp_approval]).order(process_date: :asc)
      else
        where(branch_id: current_user.userable.branch.territory.branches.pluck(:id), status: :for_head_approval).order(process_date: :asc)
      end
    end
  end
  def self.filter_cov_list(current_user, cov_type, start_date, end_date, encoded_by=nil, mis_entry = nil)
    team = current_user.userable.teams
    case cov_type
    when "All"
      if current_user.senior_officer?
        all
      end
    when "Without Branch"
      without_branch
    when "Others"
      other_members_selected(current_user)
    when "Overall"
      where(team: team)
    when "Territory"
      get_received_per_territories(current_user)
    when "For Process"
      if current_user.head? || current_user.branch_head?
        # Separate Coop and MIS based on session or params
        if current_user.head? || current_user.branch_head?
          if mis_entry == 1
            # index_cov_list(current_user.userable_id, :for_process, team, current_user)
            # .joins(:group_remit)
            # .where(group_remits: { mis_entry: 1 })
            received_team_process_coverages(current_user).where(group_remits: { mis_entry:1})
          else
            received_team_process_coverages(current_user).where(group_remits: { mis_entry: [nil, 0] })
          end
        end
      elsif current_user.senior_officer?
        if mis_entry == 1
          index_cov_list(current_user.userable_id, :for_process, team, current_user)
          .joins(:group_remit)
          .where(group_remits: { mis_entry: 1 })
                  else
                    index_cov_list(current_user.userable_id, :for_process, team, current_user)
                    .joins(:group_remit)
                    .where(group_remits: { mis_entry: [nil, 0] })
        end
      elsif current_user.analyst?
        if mis_entry == 1
          # index_cov_list(current_user.userable_id, :for_process, team, current_user)
          # .joins(:group_remit)
          received_team_process_coverages(current_user).where(group_remits: { mis_entry:1})
        else
          received_team_process_coverages(current_user).where(group_remits: { mis_entry: [nil, 0] })
        end
      elsif current_user.life_ops_head?
        if mis_entry == 1
          # index_cov_list(current_user.userable_id, :for_process, team, current_user)
          # .joins(:group_remit)
          # .where(group_remits: { mis_entry: 1 })
          received_territory_process_coverages(current_user).where(group_remits: { mis_entry:1})
        else
          received_territory_process_coverages(current_user).where(group_remits: { mis_entry: [nil, 0] })
        end
      end
    when "Reprocess"
      if current_user.head? || current_user.branch_head?
        branch_for_reprocess_approval(current_user)
      elsif current_user.senior_officer? || current_user.life_ops_head?
        territory_for_reprocess_approval(current_user)
      end
    when "Evaluated"
      if current_user.analyst?
        cov_list_analyst(current_user.userable, "", "eval")
      end
    when "Selected"
      if current_user.analyst?
        # cov_list_analyst(current_user.userable, "", "selected", encoded_by)
        where(processor: current_user.userable, status: [:for_process, :pending])
      end
    when "Processed"
      if current_user.analyst?
        cov_list_analyst(current_user.userable, "", "process")
      end
    when "Denied"
      if current_user.analyst?
        cov_list_analyst(current_user.userable, "", "denied")
      elsif current_user.life_ops_head? || current_user.userable.department_id == 32
        where(status: :denied, branch: current_user.userable.branch.territory.branches.pluck(:id), created_at: start_date..end_date)
      elsif current_user.head? || current_user.branch_head?
        index_cov_list(current_user.userable_id, :denied, team, current_user)
      elsif current_user.senior_officer?
        where(status: :denied, created_at: start_date..end_date, branch_id: current_user.userable.branch.territory.branches.pluck(:id))
      end
    when "Approved"
      if current_user.head? || current_user.branch_head?
        index_cov_list(current_user.userable_id, :approved, team, current_user)
      elsif current_user.senior_officer?
        where(status: :approved, created_at: start_date..end_date, branch_id: current_user.userable.branch.territory.branches.pluck(:id))
      elsif current_user.analyst?
        cov_list_analyst(current_user.userable, "", "approved")
      elsif current_user.life_ops_head? || current_user.userable.department_id == 32
        where(status: :approved, branch: current_user.userable.branch.territory.branches.pluck(:id), created_at: start_date..end_date)
      end
    when "Reconsider"
      if current_user.head?
        index_cov_list(current_user.userable_id, :reprocess, team, current_user)
      elsif current_user.senior_officer?
        where(status: :reprocess, created_at: start_date..end_date)
      end
    when "Reassess"
      if current_user.head?
        index_cov_list(current_user.userable_id, :reassess, team, current_user)
      elsif current_user.senior_officer?
        where(status: :reassess, created_at: start_date..end_date, branch: current_user.userable.branch)
      elsif current_user.analyst?
        where(status: :reassess, created_at: start_date..end_date, processor: current_user.userable)

      end
    when "Denied"
      if current_user.head?
        index_cov_list(current_user.userable_id, :denied, team, current_user)
      elsif current_user.senior_officer?
        where(status: :denied, created_at: start_date..end_date)
      end
    when "Pending"
      if current_user.senior_officer?
        where(status: [:pending, :for_vp_approval, :for_head_approval])
      elsif current_user.head? || current_user.branch_head?
        index_cov_list(current_user.userable_id, [:pending, :for_process], team, current_user)
      end
    when "Migrated"
      where(group_remit: GroupRemit.migrated_group_remits)
    when "Pending Mem"
      if current_user.analyst?
        with_pending_members_analyst(current_user)
      elsif current_user.head?
        with_pending_members_head(current_user)
      end
    when "head approval"
      if current_user.life_ops_head?
        ProcessCoverage.team_pc_for_approval(current_user.userable.branch, current_user, current_user.userable.branch.territory)
      else
        ProcessCoverage.team_pc_for_approval(current_user.userable.branch, current_user)
      end
  when "vp approval" then ProcessCoverage.for_vp_approvals(current_user)

    end

  end


  def self.index_cov_list(approver_id, status, team, current_user=nil)
    if status == "for_process"
      includes(:group_remit).where(status: status, processor: nil, branch: current_user.userable.branch).where(group_remit: {mis_entry: 1})
    else
      where(status: status, branch: current_user.userable.branch)
    end
  end

  def self.cov_list_analyst(user, status=nil, type=nil, encoded_by=nil)
    case type
    when nil
      teams = EmployeeTeam.where(employee: user).pluck(:team_id)
      # where(processor: nil, status: status, team: teams)
      where(processor: nil, status: status, branch: user.branch)
      # where(processor: nil, status: status, team: user.team)
      # where(team: user.team, status: status)
    when "process"
      # where(processor: user, status: ["approved", "denied"])
      where(status: ["approved", "denied"]).where(arel_pcs[:who_approved_id].eq(user.id).or(arel_pcs[:who_processed_id].eq(user.id).and(arel_pcs[:who_approved_id].not_eq(nil))))
      # where(team: user.team, status: ["approved", "denied"])
    when "eval"
      where(processor: user, status: ["for_head_approval", "for_vp_approval"])
    #   where(team: user.team, status: ["for_head_approval", "for_vp_approval"])
    when "selected"
      if encoded_by == "mis"
        includes(:group_remit).where(group_remit: {mis_entry: true}).where(processor: user, status: ["for_process", "pending"])
      else
        includes(:group_remit).where.not(group_remit: {mis_entry: true}).where(processor: user, status: ["for_process", "pending", "for_head_approval", "for_vp_approval"])
      end
    when "approved"
      # where(status: :approved).where(arel_pcs[:who_approved_id].eq(user.id).or(arel_pcs[:who_processed_id].eq(user.id).and(arel_pcs[:who_approved_id].not_eq(nil))))
      if user.user.analyst?
        where(status: :approved, processor: user)
      else
        # where(status: :approved, team: user.heads_team)
        where(status: :approved, branch: user.branch)
      end
    when "denied"
      # where(status: :denied).where(arel_pcs[:who_approved_id].eq(user.id).or(arel_pcs[:who_processed_id].eq(user.id).and(arel_pcs[:who_approved_id].not_eq(nil))))
      if user.user.analyst?
        where(status: :denied).where(processor: user)
      else
        where(status: :denied).where(branch: user.branch)
      end
    when "pending"
      where(status: :for_process, processor: user)
    when "for_process"
      where(status: ["for_process", "pending"], processor: user)
    end
  end

  def self.for_head_approvals(user)
    team = user.userable.teams
    where(status: :for_head_approval, approver_id: user.userable_id, branch: user.userable.branch)
  end

  def self.for_vp_approvals(user)
    if user.userable.branch.territory.id == 3
      where(status: :for_vp_approval, branch_id: user.userable.branch.territory.branches.pluck(:id))
    else
      where(status: [:for_vp_approval, :for_head_approval], branch_id: user.userable.branch.territory.branches.pluck(:id))
    end
  end

  def check_approver
    self.process_date == nil && self.evaluate_date != nil
  end

  # def set_batches_for_review
  #   self.group_remit.batches.each do |batch|
  #     batch.update_attribute(:insurance_status, :for_review)
  #   end
  # end


  def self.to_csv
    attributes = %w{id cooperative plan marketing gross_premium coop_service_fee agent_commission net_premium region processor}

    CSV.generate(headers: true) do |csv|
      csv << attributes

      all.each do |pc|
        csv << attributes.map{ |attr| pc.send(attr) }
      end
    end
  end

  def self.get_reports(type, date_from, date_to, current_user)
    # date_from = Date.strptime(date_from, "%m-%d-%Y")
    # date_to = Date.strptime(date_to, "%m-%d-%Y")

    case type
    when 0 # ALL status
      if current_user.life_ops_head? || current_user.senior_officer?
        includes(branch: :territory).where(branch: { territory: current_user.userable.branch.territory }).where.not(status: :migrated).order(:created_at)
      elsif current_user.head? || current_user.branch_head?
        includes(branch: :territory).where(branch_id: current_user.userable.branch.id ).where.not(status: :migrated).order(:created_at)
      end
    when 1 # UNPROCESSED
      includes(branch: :territory).where(status: :for_process, created_at: date_from..date_to, branch: { territory: current_user.userable.branch.territory } ).order(:created_at)
    when 2 # PROCESSED
      includes(branch: :territory).where(status: [:approved, :denied], created_at: date_from..date_to, branch: { territory: current_user.userable.branch.territory } ).order(:created_at)
    when 3 # RECEIVED
      includes(branch: :territory).where(branch: { territory: current_user.userable.branch.territory }, processor: nil).where.not(status: :migrated).order(:created_at)
    end

  end

  def self.arel_pcs
    arel_table
  end

  def approval(current_user, net_premium=nil, status=nil)
    if current_user.analyst?
      if status.present?
        updated_status = case status
          when "For VP" then :for_vp_approval
          when "For Head" then :for_head_approval
          when "Approve by COSO" then :approved_by_coso
        end
        if updated_status == :approved_by_coso
          approver = current_user.userable.branch.territory.coso
          self.update!(status: :approved, who_processed: current_user.userable, process_date: Date.today, evaluate_date: Date.today, who_approved: approver)
          updated_status
        else
          self.update!(status: updated_status, who_processed: current_user.userable, process_date: Date.today, evaluate_date: Date.today)
          updated_status
        end
      else
        if net_premium <= current_user.get_und_authority_level && count_batches("denied") <= 0
          # self.create_invoice_request

          if group_remit.with_deficiency? && group_remit.agreement.decorate.is_lppi?
            self.update!(status: :approved, who_processed: current_user.userable, who_approved: current_user.userable.get_approver, process_date: Date.today, evaluate_date: Date.today)
            :with_deficiency
          else
            self.update!(status: :approved, who_processed: current_user.userable, who_approved: current_user.userable, process_date: Date.today, evaluate_date: Date.today)
            :within_ua_authority_level
          end
        else
          self.update!(status: :for_head_approval, who_processed: current_user.userable, process_date: Date.today)
          # notify_head(
          #   "New Processing Sheet for Your Approval",
          #   "A new remittance from Cooperative: #{group_remit.agreement.cooperative.name}\n" \
          #   "has been processed.\n",current_user
          # )
          :for_head_approval
        end
      end
    elsif current_user.head?
      if net_premium <= current_user.get_und_authority_level
        # self.create_invoice_request

        self.update!(status: :approved, who_approved: current_user.userable, evaluate_date: Date.today)
        :approved_by_head
      else
        self.update!(status: :for_vp_approval)
        :for_vp_approval
      end
    elsif current_user.senior_officer?
      # self.create_invoice_request

      self.update!(status: :approved, who_approved: current_user.userable, evaluate_date: Date.today)
      :approved_by_vp

    elsif current_user.branch_head?
      self.update(status: :approved, who_approved: current_user.userable, evaluate_date: Date.today)
      :approved_by_branch_head

    elsif current_user.life_ops_head?
      self.update(status: :approved, who_approved: current_user.userable, evaluate_date: Date.today)
      :approved_by_life_ops_head
    end
  end

  def create_invoice_request
    ActiveRecord::Base.transaction do
      gr = self.group_remit

      unless gr.is_old_process?
        self.invoice_requests.create!
        self.update!(for_invoice: true)
      end

      if gr.agreement.decorate.is_lppi?
        gr.loan_batches.where(insurance_status: :denied).each do |batch|
          if batch.unused_loan_id.present? && batch.unused_loan_id != 0
            LoanInsurance::Batch.find(batch.unused_loan_id).update(status: :recent)
          end
        end
      end
    end
  end

  def self.get_analyst_approved_pcs(current_user, pc_ids)
    where(status: [:approved, :denied], processor: current_user.userable).where.not(id: pc_ids)
  end

  def update_reprocess(current_user, status=nil)
    if current_user.analyst?
      self.update(reprocess_status: :reprocess_requested)
      return :requested
    elsif current_user.head? || current_user.branch_head? || current_user.life_ops_head? || current_user.senior_officer?
      if status == "approve"
        self.update(reprocess_status: :reprocess_approved, reprocess: true, status: :for_process)
        group_remit.under_review!
        return :approved
      elsif status == "requested"
        self.update(reprocess_status: :reprocess_requested)
        return :requested
      else
        self.update(reprocess_status: :reprocess_denied)
        return :denied
      end
    end
  end

  def user_checking_action?(current_user)
    if current_user.analyst?
      ["for_process", "pending", "reassess"].include?(status) && processor == current_user.userable
    elsif current_user.head? || current_user.branch_head? || current_user.life_ops_head?
      if processor == current_user.userable
        return true
      else
        (for_head_approval? && (current_user.head? || current_user.branch_head? || current_user.life_ops_head?)) || processor == current_user.userable || (for_vp_approval? && group_remit.total_premium("approved") <= current_user.get_und_authority_level)
      end
    elsif current_user.senior_officer?
      (for_head_approval? || for_vp_approval?) && current_user.senior_officer?
    end

    # if current_user.analyst?
    #   ["for_process", "pending", "reassess"].include?(status) && processor == current_user.userable
    # else
    #   true
    # end
  end

end
