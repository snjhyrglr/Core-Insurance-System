class Claims::ProcessClaim < ApplicationRecord
  attr_accessor :batch_id, :coop_bank
  before_destroy :remove_from_loan_batch

  before_save :get_age

  validates_presence_of :cooperative_id, :agreement_id, :entry_type, :date_incident

  def to_s
    insurable.full_name.titleize
  end

  scope :grouped_benefits_sum, -> {
    joins(claim_benefits: :benefit)
    .select('benefits.name, SUM(claim_benefits.amount) AS total_amount')
    .group('benefits.name')
  }

  scope :for_process, ->(branch_id) { joins(geo_region: :branch).where(user_id: nil, branches: { id: branch_id }).where.not(entry_type: :coop) }
  scope :get_by_user, ->(user, branch_id) { joins(geo_region: :branch).where(user_id: user, branches: { id: branch_id }).where.not(entry_type: :coop, claim_route: :released) }
  scope :get_by_user_coop, ->(user, branch_id) { joins(geo_region: :branch).where(user_id: user, entry_type: :coop, branches: { id: branch_id }).where.not(claim_route: :released) }
  scope :by_coop, ->(cooperative_id) { joins(geo_region: :branch).where(cooperative_id: cooperative_id).where.not(claim_route: :released) }
  scope :get_by_set_user, ->(user_id, branch_id) { joins(geo_region: :branch).where(user_id: user_id, branches: { id: branch_id }) }
  scope :evaluator, ->(user) { joins(:claim_approvers).where(claim_route: :evaluator_review, claim_approvers: { user: user }) }
  scope :evaluator_view, ->(user) { joins(:claim_approvers).where(claim_approvers: { user: user }) }
  scope :coso_evaluate, ->(user) { joins(:claim_approvers).where(claim_route: :evaluation_coso, claim_approvers: { user: user }) }
  scope :by_coso, ->(territory) { joins(geo_region: :branch).where(branches: { territory: territory }) }
  # scope :by_branch, ->(branch_id) { joins(geo_region: :branch).where(branches: { id: branch_id }) }
  scope :by_branch, ->(branch_id) { joins(geo_region: :branch).where(branches: { territory_id: Branch.find(branch_id).territory.id }) } # change to territory
  scope :get_by_agent, ->(user, branch_id) { joins(geo_region: :branch).where(entry_type: :coop, branches: { id: branch_id }).where.not(claim_route: :released) }
  scope :coop_process, ->(branch_id, fiscal_year) { 
    scope = joins(geo_region: :branch).where(user_id: nil, entry_type: :coop, branches: { territory_id: @my_branch.territory.id })
    if fiscal_year.present? 
      scope = scope.where(date_file: fiscal_year.start_date..fiscal_year.end_date)
    end
    scope
  }
  scope :by_region_and_year, ->(region_id, fiscal_year) {
    scope = joins(cooperative: :geo_region)
    scope = scope.where(geo_regions: { id: region_id }) if region_id.present?
    if fiscal_year.present?
      scope = scope.where(date_file: fiscal_year.start_date..fiscal_year.end_date)
    end
    scope
  }
  
    


  enum nature_of_claim: {
    LIFE: 0, # Life
    HIB: 1, # Hospital Income Benefit
    AMR: 2, # Accidental Medical Reimbursement
    AD: 3, # Accidental Dismemberment
    TPD: 4, # Total & Permanent Disability
    ADD: 5 # Accidental Death & Dismemberment
  }

  enum entry_type: {
    claim: 0,
    coop: 1
  }

  enum payout_type: {
    check_voucher: 0,
    debit_advice: 1,
    bank_transfer: 2
  }

  enum status: {
    approved: 0,
    denied: 1,
    pending: 2,
    reconsider: 3,
    evaluation: 4,
    denied_due_to_non_compliance: 5,
    reconsider_approved: 6,
    reconsider_denied: 7,
    assessment: 8,
    filing: 9
  }

  enum claimant_relation: {
    'Spouse' => 0,
    'Parent' => 1,
    'Sibling' => 2,
    'Child' => 3
  }

  enum claim_route: {
    coop_file: 0, # file_claim
    documentation_review: 1, # submitted # Claims filed
    claim_filed: 2,
    claim_review: 3, # processing
    evaluator_review: 4,
    evaluation_coso: 5,
    evaluation_president: 6,
    process_completed: 7, # approved
    payment_procedure: 8, # payment
    denied_claim: 9, # denied
    reconsider_review: 10,
    payment_rejected: 11, # if accounting reject the request for payment
    claimable: 12,
    paid: 13, # paid
    voucher_generated: 14,
    approve_audit: 15,
    pending_audit: 16,
    analyst_file: 17,
    non_compliant: 18,
    incomplete_document: 19,
    reconsider_coso: 20,
    verify_hardcopy_document: 21,
    issuance_denied_letter: 22,
    payment_preparation: 23,
    retrieval: 24,
    pending_claim: 25,
    reinsurance_verification: 26,
    reinsurance_verified: 27,
    claims_fund_preparation: 28,
    claims_fund_head_approval: 29,
    released: 30,
    payment_ready: 31
  }

  belongs_to :insurable, polymorphic: true
  # belongs_to :coop_member
  belongs_to :user, optional: true
  belongs_to :cooperative
  has_one :geo_region, through: :cooperative
  has_one :branch, through: :geo_region
  # has_one :territory, through: :branches
  belongs_to :coop_branch, optional: true
  belongs_to :agreement
  belongs_to :agreement_benefit, optional: true
  belongs_to :cause, optional: true
  belongs_to :claim_type
  belongs_to :claim_type_nature, optional: true
  belongs_to :claim_retrieval, optional: true
  has_many :process_tracks, as: :trackable, dependent: :destroy
  has_one :claim_cause, dependent: :destroy
  has_one :claim_reinsurance, dependent: :destroy, class_name: 'Claims::ClaimReinsurance'
  has_many :claim_benefits, dependent: :destroy
  has_many :claim_coverages, dependent: :destroy
  has_many :claim_remarks, dependent: :destroy
  has_many :claim_attachments, dependent: :destroy
  has_many :claim_document_requests, dependent: :destroy
  has_many :claim_confinements, dependent: :destroy
  has_many :claim_distributions, dependent: :destroy
  has_many :remarks, as: :remarkable, dependent: :destroy
  has_many :cf_availments, dependent: :destroy, class_name: 'Claims::CfAvailment'
  has_many :claim_approvers, class_name: "Claims::ClaimApprover", dependent: :destroy
  has_one :loan_batch, dependent: :destroy, class_name: 'LoanInsurance::Batch'
  has_many :voucher_requests, as: :requestable, dependent: :destroy, class_name: 'Accounting::VoucherRequest'

  def self.ransackable_attributes(auth_object = nil)
    ['age', 'agreement_benefit_id', 'agreement_id', 'approval', 'cause_id', 'claim_filed', 'claim_route', 'claim_type_id', 'claim_type_nature_id', 'claimant_contact_no', 'claimant_email',
'claimant_name', 'coop_member_id', 'cooperative_id', 'created_at', 'date_file', 'date_incident', 'entry_type', 'id', 'payment', 'payout_type', 'processing', 'relationship', 'status', 'updated_at']
  end
  def self.ransackable_associations(auth_object = nil)
    ['cooperative', 'coop_member', 'insurable']
  end

  def self.get_route (i)
    claim_routes.key(i)
  end

  def self.agent_coop_claims(year, coop_ids)
    where(
      date_file: year.start_date..year.end_date,
      cooperative_id: coop_ids
    )
  end

  def get_total_tat
    start_date = self.process_tracks.order(created_at: :desc).take.created_at
    end_date = self.process_tracks.order(created_at: :asc).take.created_at
    seconds_difference = (start_date.to_time - end_date.to_time).to_i
    days = (seconds_difference / 1.day).to_i
    hours = ((seconds_difference % 1.day) / 1.hour).to_i
    return "#{days} days, #{hours} hours"
  end

  def payable
    cooperative
  end

  def display_route(claim_routes)
    claim_route.to_s.humanize.titleize
  end

  def get_processor_team
    unless self.user.nil?
      self.user.userable.employee_team.team
    end
  end

  def get_benefit_claim_total
    # ClaimBenefit.where(process_claim: pc).sum(:amount)
    claim_benefits.sum(:amount)
  end

  def check_authority_level(max_amount)
    # raise 'error'
    if get_benefit_claim_total <= max_amount
      return true
    else
      return false
    end
  end

  def get_age
    unless self.date_incident.nil? && self.date_file.nil?
      today = self.date_incident
      birthdate = self.insurable.birthdate
      self.age = today.year - birthdate.year

      # Adjust age if the user's birthday hasn't occurred yet this year
      self.age -= 1 if today < birthdate + age.years

    else
      self.age = 0
    end
  end

  def check_claim_amount
    sum_amount = self.claim_coverages.where(coverage_type: 'Current').sum(:amount_cover)
    if sum_amount == self.claim_benefits.sum(:amount) && sum_amount == self.claim_distributions.sum(:amount)
      return true
    else
      return false
    end
  end

  def attach_document_status
    required_docs = claim_type.claim_type_documents.where(required: true)
    uploaded_docs = claim_attachments

    missing_requested_docs = []
    if incomplete_document?
      requested_docs = claim_document_requests
      missing_requested_docs = requested_docs.pluck(:claim_type_document_id) - uploaded_docs.pluck(:claim_type_document_id)
    end

    missing_required_docs = required_docs.pluck(:id) - uploaded_docs.pluck(:claim_type_document_id)
    status = 1 if missing_requested_docs.any? || missing_required_docs.any?
    status_message = if missing_requested_docs.any?
                       'Please upload the requested documents'
                     elsif missing_required_docs.any?
                       'Please upload the required documents'
                     else
                       'All required documents are uploaded'
                     end

    {
      status: status,
      status_message: status_message
    }

  end

  def remove_from_loan_batch
    if self.loan_batch.present?
      self.loan_batch.process_claim_id = nil
      self.loan_batch.save
    end
  end

  def get_lppi_benefits
    coverages = LoanInsurance::Batch.joins(:group_remit).where(group_remit: { agreement: self.agreement }, coop_member: self.insurable, expiry_date: self.date_incident..)
    if self.claim_coverages.empty?
      all_coverages = LoanInsurance::Batch.joins(:group_remit).where(coop_member: self.insurable, group_remit: { agreement_id: self.agreement_id })
      all_coverages.each do |c|
        if self.date_incident > c.expiry_date
          Claims::ClaimCoverage.create!(process_claim_id: self.id, orno: c.group_remit.official_receipt, effectivity: c.effectivity_date, expiry: c.expiry_date, amount: c.loan_amount,
          amount_cover: 0, coverage_type: 'Previous')
        else
          Claims::ClaimCoverage.create!(process_claim_id: self.id, orno: c.group_remit.official_receipt, effectivity: c.effectivity_date, expiry: c.expiry_date, amount: c.loan_amount,
          amount_cover: c.loan_amount, coverage_type: 'Current')
        end
      end
      self.claim_benefits.create!(benefit_id: 1, amount: coverages.sum(:loan_amount)) if coverages.sum(:loan_amount) > 0
      self.claim_distributions.create!(name: self.cooperative.name, relationship: 'Cooperative', amount: coverages.sum(:loan_amount)) if self.claim_distributions.empty? && coverages.sum(:loan_amount) > 0
    end
  end

  def get_group_benefits
    agreement_beneft = AgreementBenefit.find(self.agreement_benefit_id)
    unless agreement_benefit.nil?
      agreement_benefit.product_benefits.where(main: 1).each do |pb|
        self.claim_benefits.create!(benefit_id: pb.benefit_id, amount: pb.coverage_amount)
      end

      coverages = Batch.where(coop_member: self.insurable, agreement_benefit: self.agreement_benefit, expiry_date: self.date_incident..)
      coverages.each do |c|
        Claims::ClaimCoverage.create!(process_claim_id: self.id, batch_id: c.id, orno: c.group_remit.official_receipt, effectivity: c.effectivity_date, expiry: c.expiry_date,
amount: self.claim_benefits.sum(:amount), amount_cover: self.claim_benefits.sum(:amount), coverage_type: 'Current')
      end
      coverages = Batch.where(coop_member: self.insurable, agreement_benefit: self.agreement_benefit, expiry_date: ..self.date_incident)
      coverages.each do |c|
        Claims::ClaimCoverage.create!(process_claim_id: self.id, batch_id: c.id, orno: c.group_remit.official_receipt, effectivity: c.effectivity_date, expiry: c.expiry_date,
amount: self.claim_benefits.sum(:amount), amount_cover: self.claim_benefits.sum(:amount), coverage_type: 'Previous')
      end
    end
  end

  def import_product_benefit
    unless self.claim_type.name == 'Hospital confinement claim'
      # raise "error"
      @product_benefit = ProductBenefit.where(agreement_benefit: self.agreement_benefit)
      @product_benefit.each do | pb |
        self.claim_benefits.create(process_claim_id: self.id, benefit_id: pb.benefit_id, amount: pb.coverage_amount)
      end
    end
  end

  # def get_approvers(my_user, authority_level)
  #   claim_approver = Claims::ClaimApprover.find_by(process_claim: self, authority_level: authority_level)

  #   if claim_approver.nil?
  #     Claims::ClaimApprover.create!(process_claim: self, authority_level: authority_level, user: my_user)
  #   else
  #     claim_approver.update!(user: my_user)
  #     self.update!(user: my_user) if self.user.nil?
  #   end


  #   # adds head approver if authority level is below the total benefit amount
  #   if authority_level.maxAmount < self.claim_benefits.sum(:amount)
  #     head_approver = my_user.userable.get_approver.user
  #     Claims::ClaimApprover.create!(process_claim: self, authority_level: head_approver.get_claims_authority_level_only, user: head_approver)
  #   end
  # end

  def get_claim_amount(type)
    if type == 'amount'
      self.claim_coverages.sum(:amount)
    elsif type == 'cover'
      self.claim_coverages.sum(:amount_cover)
    end
  end

  def self.to_csv
    # CSV.generate(col_sep: ";") do |csv|
    CSV.generate do |csv|
      csv << ['id', 'Date File','Cooperative', 'Marketing', 'Area', 'Insured', 'Age', 'Plan', 'Amount', 'Amount Released', 'Date Released', 'Payment', 'Claim Type', 'Medical Code', 'Nature of Claim', 'Claim Status', 'Route',
'Retrieval', 'Processor', 'CA Team', 'created_at']
      all.each do |reg|
        csv << [reg.id, reg.date_file, reg.cooperative.name, reg.agreement.agent, 'Area', reg.insurable.get_fullname, reg.age, reg.agreement.plan, reg.get_claim_amount('amount'),
reg.get_claim_amount('cover'), reg.date_release, reg.mode_payment, reg.claim_type, reg.cause, reg.claim_type_nature, reg.status.humanize, reg.claim_route.humanize, reg.claim_retrieval, reg.user, 'CA Team', reg.created_at]
      end
    end
  end







  # scope :by_user_team, ->(user) {
  #   joins(cooperative: { team_district: :team })
  #   .where(teams: { id: user.teams.pluck(:id) })
  # }
  scope :for_team, ->(team) { joins(:cooperative).where(cooperatives: { id: team.cooperative_ids }) }

  # has_one :claim_request_for_payment, dependent: :destroy
  accepts_nested_attributes_for :claim_cause
  # belongs_to :batch
  has_many :claim_documents
  accepts_nested_attributes_for :claim_documents

  ModePayment = ["Bank Transfer", "Check", "Claims Fund", "Petty Cash"]

end
