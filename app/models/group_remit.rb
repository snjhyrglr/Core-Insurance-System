class GroupRemit < ApplicationRecord
  include SubstringExtractor

  before_destroy :delete_associated_batches
  # before_validation :check_if_unique_name

  include MeiliSearch::Rails
  extend Pagy::Meilisearch

  meilisearch index_uid: 'agent_group_remits' do
    attribute :name, :searchable_or_no, :status
    attribute :coop_name do
      self.agreement.cooperative.name
    end
    searchable_attributes [:name, :searchable_or_no, :coop_name]
    filterable_attributes [:searchable_or_no, :name, :coop_name]
  end

  scope :agent_mis_encoded, -> (agent) { includes(:agreement, :process_coverage).where(agreement: {agent: agent}, mis_entry: true).where.not(process_coverage: { status: :migrated}) }
  scope :agent_mis_encoded_with_process_coverage, -> (agent) { 
  includes(:agreement, :process_coverage)
    .where(agreement: {agent: agent}, mis_entry: true)
    .where.not(process_coverage: { id: nil, status: :migrated })
  }
  scope :agent_coop_encoded, -> (agent) { includes(:agreement, :process_coverage).where(agreement: {agent: agent}, mis_entry: false).where.not(process_coverage: { status: :migrated}) }
  scope :untransmitted, -> { where.not(id: TransmittalOr.with_ors_already) }
  scope :batch_remits, -> { where(:type => "BatchRemit")}
  scope :loan_remits, -> { where(:type => "LoanInsurance::GroupRemit")}
  scope :remittances, -> { where(:type => "Remittance")}
  scope :for_renewal_or_pending_remittances, -> (current_user) {
    if current_user.is_coop_user?
      where(coop_branch: current_user.userable.coop_branch, status: [:pending, :for_renewal], type: 'Remittance', mis_entry: false)
    elsif current_user.is_mis?
      where(status: [:pending, :for_renewal], type: 'Remittance', mis_user: current_user.id, mis_entry: true)
    else
      where(status: [:pending, :for_renewal], type: 'Remittance')
    end
  }
  scope :mis_entries,  -> (user_id = nil) {
    user_id.present? ? where(mis_entry: true, mis_user: user_id) : where(mis_entry: true) # return all mis entries if user_id is nil
  }
  scope :encoded_within_date_range, ->(date_from, date_to) {
    where(created_at: date_from&.to_date&.beginning_of_day..date_to&.to_date&.end_of_day)
  }
  scope :for_ors, -> {
      joins(:process_coverage)
      .where(mis_entry: true, process_coverage: { status: :approved, for_invoice: true })
  }

  scope :migrated_group_remits, -> {
    where(id: LoanInsurance::Batch.where.not(old_cov_code: nil).distinct.pluck(:group_remit_id))
  }
  scope :remittance_with_for_correction_lppi, -> {
    includes(loan_batches: :batch_remarks, agreement: :cooperative).where(batch_remarks: { status: :mis_correction }, type: "LoanInsurance::GroupRemit")
  }
  scope :remittance_with_corrected_lppi, -> {
    includes(loan_batches: :batch_remarks).where(batch_remarks: { status: :corrected }, type: "LoanInsurance::GroupRemit")
  }

  validates :coop_branch, presence: true, if: :new_record?
  # validates :official_receipt, uniqueness: { scope: :or_date }, allow_nil: true

  belongs_to :agreement, optional: true
  has_many :reference_receipt_group_remits, dependent: :destroy
  has_many :reference_receipts, through: :reference_receipt_group_remits
  # belongs_to :reference_receipt, optional: true

  has_one :cooperative, through: :agreement
  belongs_to :anniversary, optional: true
  belongs_to :coop_branch, optional: true

  has_many :coop_input_statuses, dependent: :destroy
  has_many :batch_input_statuses
  has_many :remarks, as: :remarkable, dependent: :destroy
  has_many :batch_group_remits
  has_many :batches, through: :batch_group_remits
  has_many :claim_coverages, through: :batches
  has_many :denied_members, dependent: :destroy
  has_many :notifications, through: :process_coverage
  has_many :payments, as: :payable, dependent: :destroy
  has_many :loan_batches, dependent: :destroy, class_name: "LoanInsurance::Batch"
  has_many :transmittable_ors, as: :transmittable, inverse_of: :transmittable
  has_many :transmittals, through: :transmittable_ors
  has_many :transmittal_ors, as: :transmittable, inverse_of: :transmittable, class_name: "TransmittalOr"
  # has_many :cashier_entries, class_name: "Treasury::CashierEntry"
  has_many :cashier_entries, as: :entriable, class_name: "Treasury::CashierEntry"
  has_one :process_coverage, dependent: :destroy
  # has_one :cashier_entry, class_name: "Treasury::CashierEntry"
  has_one :progress_tracker, as: :trackable, dependent: :destroy

  accepts_nested_attributes_for :payments
  delegate :cooperative, to: :agreement

  enum status: {
    pending: 0,
    under_review: 1,
    for_payment: 2,
    payment_verification: 3,
    paid: 4,
    for_renewal: 5,
    expired: 6,
    with_pending_members: 7,
    with_substandard_members: 8,
    reupload_payment: 9,
    deleted: 10
  }

  enum refund_status: {
    unrefunded: 0,
    ready_for_refund: 1,
    refunded: 2
  }

  GR_CLASS = ["LoanInsurance::GroupRemit", "Remittance", "BatchRemit"]

  def self.unselected_member_ids
    joins(:batches).pluck(:coop_member_id)
  end

  def to_s
    name.present? ? name : official_receipt
  end

  def receipt
    self.official_receipt || self.cashier_entries&.or_no
  end

  def receipt_date
    self.or_date || self.cashier_entries&.or_date
  end

  def plan_acronym
    agreement.plan.acronym
  end

  def show_ors
    cashier_entries.map { |entry| "#{entry.or_no} (#{entry.or_date.strftime('%m-%d-%Y')})" }.join(", ")
  end

  # * group remit renewal
  def renew(current_user)
    new_group_remit = self.dup
    new_group_remit.set_terms_and_expiry_date(self.expiry_date + 1.year)
    # new_group_remit.expiry_date = self.expiry_date + 1.year # Assuming the renewal duration is 1 year from the current date
    new_group_remit.status = :for_renewal
    new_group_remit.type = "Remittance"
    # new_group_remit.name = "#{GroupRemit.extract_from_substring(self.name, ('GYRT' or 'LPPI'))} RENEWAL"
    new_group_remit.batch_remit_id = self.id
    self.status = :for_renewal
    self.set_terms_and_expiry_date(self.expiry_date + 1.year)
    self.save!
    # new_group_remit.effectivity_date = self.effectivity_date + 1.year
    new_group_remit.save!
    gr_count = agreement.group_remits.remittances.where("created_at >= ?", Date.today.beginning_of_month).count
    new_group_remit.name = "#{agreement.plan.acronym.upcase}-#{new_group_remit.id}-#{Date.today.strftime('%-m%y')}-#{gr_count+1}R"
    new_group_remit.save!

    # agreement = new_group_remit.agreement

    removed_batches = [] # To store the batches that are removed from the renewal

    self.batches.includes(coop_member: :member).approved.each do |batch|
      existing_coverage = agreement.agreements_coop_members.find_by(coop_member_id: batch.coop_member.id)

      new_batch = Batch.new(coop_member_id: batch.coop_member.id)
      new_batch.previous_effectivity_date = batch.effectivity_date
      new_batch.previous_expiry_date = batch.expiry_date
      b_rank = batch.agreement_benefit

      Batch.process_batch(
        new_batch,
        new_group_remit,
        b_rank)

      new_group_remit.batches << new_batch

      if new_batch.member_details.age(new_group_remit.effectivity_date) >= new_batch.agreement_benefit.exit_age
        new_batch.insurance_status = :denied
        new_batch.batch_remarks.build(
          remark: "Member age is over the maximum age limit of the plan.",
          status: :denied,
          user_type: "CoopUser",
          user_id: current_user.userable.id
        )
      else
        new_batch.insurance_status = :for_review
      end

      new_batch.save!

      if batch.batch_dependents.present?
        batch.batch_dependents.each do |dependent|
          new_dependent = dependent.dup
          new_dependent.batch_id = new_batch.id
          new_dependent.set_premium_and_service_fees(dependent.agreement_benefit, new_group_remit)
          new_dependent.save!
        end
      end

      batch.batch_beneficiaries.each do |beneficiary|
        new_beneficiary = beneficiary.dup
        new_beneficiary.batch_id = new_batch.id
        new_beneficiary.save!
      end
    end

    renewal_result = {
      new_group_remit: new_group_remit,
      removed_batches: removed_batches
    }
  end

  # * group remit creation
  def self.process_group_remit(group_remit, anniversary_date, anniv_id)
    group_remit.set_terms_and_expiry_date(anniversary_date)
    agreement = group_remit.agreement
    anniv_type = agreement.anniversary_type

    if anniv_type.downcase == "multiple" || anniv_type.downcase == "single"
      group_remit.anniversary_id = anniv_id
    end
  end

  def set_name
    agreement = self.agreement
    anniv_type = agreement.anniversary_type

    if (anniv_type.downcase == "12 months" or anniv_type.nil?) && self.instance_of?(BatchRemit)
      self.name = "#{self.effectivity_date.strftime('%B').upcase} MASTERLIST - #{self.coop_branch.name.upcase}"
    elsif self.instance_of?(BatchRemit)
      self.name = "MASTERLIST - #{self.coop_branch.name.upcase}"
    else
      gr_count = agreement.group_remits.remittances.where("created_at >= ?", Date.today.beginning_of_month).count
      self.name = "#{agreement.plan.acronym.upcase}-#{self.id}-#{Date.today.strftime('%-m%y')}-#{gr_count+1}"
    end

    save!
  end

  def create_notification
    # team = agreement.emp_agreements.find_by(active: true).team
    # Notification.create(notifiable: team, process_coverage: process_coverage, message: "#{self.cooperative.name} - #{self.name} submitted a checklist")
  end

  def set_under_review_status
    self.status = :under_review
    self.save!
  end

  def approve_insurance_status_of_batches
    self.batches.where(insurance_status: :for_review).update_all(insurance_status: :approved)
  end

  def coop_member_ids
    batches.pluck(:coop_member_id)
  end

  def batches_dependents
    BatchDependent.joins(batch: :group_remits)
      .where(group_remits: {id: self.id})
  end

  def batches_dependents_approved_prem
    BatchDependent.joins(batch: :group_remits)
      .where(group_remits: {id: self.id}, batch: { insurance_status: :approved })
  end

  def set_premium(insured_type)
    agreement.agreement_benefits
      .find_by(insured_type: insured_type)
      .product_benefits[0]
      .premium
  end

  def get_coop_sf
    agreement.coop_sf
  end

  def get_agent_sf
    agreement.agent_sf
  end



  def set_total_premiums_and_fees
    unless self.type == "BatchRemit"
      if self.process_coverage.status == "approved"
        # if self.mis_entry?
        #   self.status = :payment_verification
        #   payments.create!(status: :for_initialize)
        #   initialize_premium_and_fees
        #   self.update_batch_remit unless self.instance_of?(LoanInsurance::GroupRemit)
        #   self.update_batch_coverages

        #   if self.gross_premium > compute_approved_premium
        #     sf_coop = agreement.coop_sf.nil? ? 0 : agreement.coop_sf / 100
        #     self.refund_amount = (self.gross_premium - compute_approved_premium) - ((self.gross_premium - compute_approved_premium) * (sf_coop))
        #   end
        # else
        #   # self.status = :payment_verification
        #   self.status = :for_payment
        #   initialize_premium_and_fees
        #   payments.create!(status: :for_initialize, amount: approved_premium)
        #   Notification.create(notifiable: self.agreement.cooperative, message: "#{self.name} is approved and now for payment.", process_coverage: self.process_coverage)
        # end
        #
        #
        if self.is_old_process?
          self.paid!
        else
          self.status = :payment_verification
          # payments.create!(status: :for_initialize)
          # self.update_batch_remit unless self.instance_of?(LoanInsurance::GroupRemit)
          # self.update_batch_coverages
        end

        initialize_premium_and_fees

        if self.gross_premium > compute_approved_premium
          sf_coop = agreement.coop_sf.nil? ? 0 : agreement.coop_sf / 100
          self.refund_amount = (self.gross_premium - compute_approved_premium) - ((self.gross_premium - compute_approved_premium) * (sf_coop))
        end
      else
        self.status.nil? ? "under_review" : self.status
      end
    end

    self.save!
  end

  def initialize_premium_and_fees
    self.gross_premium = compute_gross_premium
    self.approved_premium = compute_approved_premium
    self.coop_commission = compute_coop_commission
    self.agent_commission = compute_agent_commission
    self.net_premium = compute_net_premium
  end

  #* PREMIUM COMPUTATIONS

  def compute_gross_premium(user = nil)
    if user&.is_coop_user?
      coop = user.userable.cooperative

      if coop&.consolidated_remittance
        return get_principal_premiums(user).to_f + get_dependent_premiums.to_f
      else
        return get_principal_premiums.to_f + get_dependent_premiums.to_f
      end
    end

    get_principal_premiums.to_f + get_dependent_premiums.to_f
  end


  def compute_approved_premium
    get_approved_principal_premiums + get_approved_dependent_premiums
  end

  def compute_denied_premium
    get_denied_principal_premiums + get_denied_dependent_premiums
  end

  def compute_net_premium
    compute_gross_premium - compute_coop_commission - compute_denied_premium
  end

  def compute_coop_commission(user = nil)
    if agreement.coop_sf || agreement.loan_rates.with_coop_service_fee.present?

      if user&.is_coop_user?
        coop = user.userable.cooperative

        if coop.consolidated_remittance
          return get_coop_commissions(user) + get_dependent_coop_commissions
        else
          return get_coop_commissions + get_dependent_coop_commissions
        end
      end

      get_coop_commissions(user) + get_dependent_coop_commissions
    else
      0
    end
  end

  def compute_agent_commission
    get_agent_commissions + get_dependent_agent_commissions
  end

  #* PREMIUM GETTERS

  def get_principal_premiums(user = nil)
    if type == "LoanInsurance::GroupRemit"

      batches_scope = loan_batches

      if user&.is_coop_user?
        coop = user.userable.cooperative

        if coop&.consolidated_remittance
          unless user.userable.admin?
            batches_scope = batches_scope.where(creator_id: user.id)
          end

          return batches_scope.sum do |batch|
            if batch.adjusted_prem.to_d > 0
              batch.adjusted_prem.to_d
            elsif batch.system_premium.to_d > 0
              batch.system_premium.to_d
            else
              batch.premium.to_d
            end
          end
        end
      else
        return loan_batches.sum do |batch|
          if batch.adjusted_prem.to_d > 0
            batch.adjusted_prem.to_d
          elsif batch.system_premium.to_d > 0
            batch.system_premium.to_d
          else
            batch.premium.to_d
          end
        end
      end

    else
      batches.sum(:premium) || 0

    end
  end



  def get_approved_principal_premiums
    case type
    when "LoanInsurance::GroupRemit"
      batches.where(insurance_status: [:approved, :for_review]).sum(:premium)
    else
      batches.approved.sum(:premium)
    end
  end

  def invoice_form_net_premium
    if self.is_old_process?
      compute_net_premium
    else
      get_net_premiums_without_ors
    end
  end

  def get_approved_premiums_without_ors
    for_invoice_batches = batches.where(invoice_id: nil)
    approved_batches = for_invoice_batches.approved.or(for_invoice_batches.reconsidered)
    prem = 0
    # prem = approved_batches.sum(:premium)
    if self.type == "LoanInsurance::GroupRemit"
      approved_batches.each do |batch|
        prem += batch.adjusted_premium_due > 0 ? batch.adjusted_premium_due : batch.premium.to_s.to_f
      end
    else
      prem = approved_batches.sum(:premium)
    end

    if self.instance_of?(Remittance)
      prem += approved_batches.includes(:batch_dependents).sum {|batch| batch.batch_dependents.approved.where(invoice_id: nil).sum(:premium) }
    end

    prem
  end

  def coop_commission_without_ors
    for_invoice_batches = batches.where(invoice_id: nil)
    approved_batches = for_invoice_batches.approved.or(for_invoice_batches.reconsidered)
    coop_prem = 0
    # coop_prem = approved_batches.sum(:coop_sf_amount)
    if self.type == "LoanInsurance::GroupRemit"
      approved_batches.each do |batch|
        coop_prem += batch.adjusted_coop_sf > 0 ? batch.adjusted_coop_sf : batch.coop_sf_amount.to_s.to_f
      end
    else
      coop_prem = approved_batches.sum(:coop_sf_amount)
    end

    if self.instance_of?(Remittance)
      coop_prem += approved_batches.includes(:batch_dependents).sum {|batch| batch.batch_dependents.approved.where(invoice_id: nil).sum(:coop_sf_amount) }
    end

    coop_prem
  end

  def agent_commission_without_ors
    for_invoice_batches = batches.where(invoice_id: nil)
    approved_batches = for_invoice_batches.approved.or(for_invoice_batches.reconsidered)
    agent_prem = approved_batches.sum(:agent_sf_amount)

    if self.instance_of?(Remittance)
      agent_prem += approved_batches.includes(:batch_dependents).sum {|batch| batch.batch_dependents.approved.where(invoice_id: nil).sum(:agent_sf_amount) }
    end

    agent_prem
  end

  def get_net_premiums_without_ors
    net_prem = get_approved_premiums_without_ors
    net_prem -= coop_commission_without_ors

    if self.instance_of?(LoanInsurance::GroupRemit)
      net_prem -= batches.approved.where(invoice_id: nil).sum(:unused) - batches.approved.where(invoice_id: nil).sum(:excess)
    end

    net_prem
  end

  def get_dependent_premiums(treasurer = nil)
    if plan_acronym.include?("GYRT")
      if treasurer
        # batches.includes(:batch_dependents)
        #   .sum {|batch| batch.batch_dependents.approved.where(invoice_id: nil).sum(:premium) }

        BatchDependent.approved
          .where(batch_id: batches.pluck(:id), invoice_id: nil)
          .sum(:premium)
      else
        # batches.includes(:batch_dependents)
        #   .sum {|batch| batch.batch_dependents.sum(:premium) }
        BatchDependent.where(batch_id: batches.pluck(:id)).sum(:premium)
      end
    else
      0
    end
  end

  def get_approved_dependent_premiums
    if plan_acronym.include?("GYRT")
      # batches.includes(:batch_dependents)
      #   .sum {|batch| batch.batch_dependents.approved.sum(:premium) }
        BatchDependent.approved
        .where(batch_id: batches.pluck(:id))
        .sum(:premium)
    else
      0
    end
  end

  def get_coop_commissions(user = nil)
    scope = batches

    if user&.is_coop_user? && !user.userable.admin?
      scope = scope.where(creator_id: user.id)
    end

    if pending? || under_review?
      coop_sf_values = scope
        .where(insurance_status: %i[encoded for_review approved pending])
        .map do |batch|

          if type == "LoanInsurance::GroupRemit"
            value = batch.under_payment? && batch.group_remit.is_old_process? ? batch.send(:calculate_service_fee, batch.rate.coop_sf, batch.system_premium) : batch.adjusted_coop_sf.to_d > 0 ? batch.adjusted_coop_sf.to_d : batch.coop_sf_amount.to_d
          else
            value = batch.coop_sf_amount.to_d
          end
          value.round(2)
        end

      return coop_sf_values.sum.round(2)
    end

    if type == "LoanInsurance::GroupRemit"
      scope = scope.approved
      scope.sum do |batch|
        batch.adjusted_coop_sf.to_f > 0 ? batch.adjusted_coop_sf.to_f : batch.coop_sf_amount.to_f
      end
    else
      scope.approved.sum(:coop_sf_amount)
    end
  end


  def get_dependent_coop_commissions
    if self.instance_of?(LoanInsurance::GroupRemit)
      0
    else
      if self.pending? || self.under_review?
        gross_dependent_coop_commissions
      else
        approved_dependent_coop_commissions
      end
    end
  end

  def gross_dependent_coop_commissions
    batches.includes(:batch_dependents).sum {|batch|
      batch.batch_dependents.where(insurance_status: %i[encoded for_review]).sum(&:coop_sf_amount)
    }
  end

  def approved_dependent_coop_commissions
    # batches.includes(:batch_dependents).sum {|batch|
    #   batch.batch_dependents.approved.sum(&:coop_sf_amount)
    # }
    BatchDependent.approved
      .where(batch_id: batches.pluck(:id))
      .sum(:coop_sf_amount)
  end

  def denied_dependent_coop_commissions
    batches.includes(:batch_dependents).sum {|batch|
      batch.batch_dependents.denied.sum(&:coop_sf_amount)
    }
  end

  def get_agent_commissions
    batches.approved.sum(:agent_sf_amount)
  end

  def get_dependent_agent_commissions
    if plan_acronym.include?("GYRT")
      batches.approved.includes(:batch_dependents).sum {|batch| batch.batch_dependents.approved.sum(&:agent_sf_amount) }
    else
      0
    end
  end

  def get_denied_principal_premiums
    if self.instance_of?(LoanInsurance::GroupRemit)
      batches.denied.sum(:premium)
    else
      batches.denied.sum(:premium)
    end
  end

  def get_denied_dependent_premiums
    if plan_acronym.include?("GYRT")
      # batches.includes(:batch_dependents).sum {|batch|
      #   batch.batch_dependents.denied.sum(&:premium)
      # }
      BatchDependent.denied
        .where(batch_id: batches.pluck(:id))
        .sum(:premium)
    else
      0
    end
  end

  def other_fees
    gross_premium - net_premium - coop_commission - batches.denied.sum(:premium)
  end

  def batches_without_beneficiaries
    batches.where.not(id: self.batches.joins(:batch_beneficiaries).select(:id))
  end

  def batches_without_health_dec
    if plan_acronym.include?("LPPI")
      batches.recent
            .where.missing(:batch_health_decs)
            .joins(:rate)
            .where('loan_insurance_batches.loan_amount > loan_insurance_rates.nel')
   else
      batches.recent.where.missing(:batch_health_decs)
    end
  end




  def batches_with_incorrect_prem
    batches.where("premium != system_premium").where("system_premium > 0")
  end

  def batches_for_correction
    batches.includes(:batch_remarks).where(batch_remarks: { status: :mis_correction})
  end

  def all_batches_have_beneficiaries?
    batches.all? { |batch| batch.batch_beneficiaries.exists? }
  end

  def set_terms_and_expiry_date(anniversary_date)
    anniversary_type = self.agreement.anniversary_type

    if anniversary_type.downcase == "12 months" or anniversary_type.nil?
      self.terms = 12
      self.effectivity_date = Date.today.beginning_of_month
      self.expiry_date = anniversary_date
    elsif anniversary_type.downcase == "single"
      self.expiry_date = set_expiry_date(anniversary_date)
      terms = set_terms(self.expiry_date)
      self.terms = terms <= 0 ? terms + 12 : terms
      self.effectivity_date = Date.today


      if anniversary_date.day > Date.today.day
        self.terms += 1 unless self.terms >= 12
      end
    end
  end

  def set_expiry_date(anniversary_date)
    anniv = anniversary_date

    while anniv < Date.today do
      anniv += 1.year
    end

    (anniv.month == Date.today.month && anniv.year == Date.today.year) ? (anniv + 1.year) : anniv
  end



  def set_terms(anniversary_date)
    terms = (anniversary_date.year * 12 + anniversary_date.month) - (Date.today.year * 12 + Date.today.month)
  end

  def self.expiry_dates
    pluck(:expiry_date).map { |date| date&.strftime("%m-%d") }
  end

  def batches_all_renewal?
    batches.all? { |batch| batch.status == "renewal" }
  end

  def update_batch_remit(invoice, reverse: false)
    BatchRemit.process_batch_remit(batch_remit, invoice.batches, reverse: reverse)
  end

  def update_batch_coverages(invoice, reverse: false)
    invoiced_batches = self.instance_of?(LoanInsurance::GroupRemit) ? invoice.loan_batches : invoice.batches

    invoiced_batches.includes(:coop_member).each do |batch|
      coop_member = batch.coop_member

      if reverse
        coverage = agreement.agreements_coop_members.find_by(
                    coop_member_id: coop_member.id,
                    status: batch.status,
                    expiry: batch.expiry_date,
                    effectivity: batch.effectivity_date
                  )

        coverage.destroy!
      else
        coverage = agreement.agreements_coop_members.new(coop_member_id: coop_member.id)
        coverage.status = batch.status
        coverage.expiry = batch.expiry_date
        coverage.effectivity = batch.effectivity_date
        coverage.save!
      end
    end
  end

  def approved_payment
    payments.approved.last
  end

  def sum_approved_batches_premium
    batches.where(insurance_status: :approved).sum(:premium)
  end

  def sum_approved_batches_unused
    batches.where(insurance_status: :approved).sum(:unused)
  end

  def sum_approved_batches_sf
    batches.where(insurance_status: :approved).sum(:coop_sf_amount) + batches.where(insurance_status: :approved).sum(:agent_sf_amount)
  end

  def count_approved_batches
    batches.where(insurance_status: :approved).count
  end

  def count_batches
    batches.count
  end

  def sum_approved_batches_net_prem
    case plan_acronym
    when "LPPI"
      if agreement.unusable?
        sum_approved_batches_premium - (sum_approved_batches_unused + sum_approved_batches_sf)
      else
        sum_approved_batches_premium - sum_approved_batches_sf
      end
    else
      sum_approved_batches_premium - sum_approved_batches_sf
    end
  end

  def sum_refund_amount
    if plan_acronym == "LPPI"
      (get_denied_principal_premiums) - (denied_coop_sf)
    else
      (gross_premium - compute_approved_premium) - ((gross_premium - compute_approved_premium) * (agreement.coop_sf.to_s.to_d / 100))
    end
  end

  def get_or_date
    if mis_entry?
      or_date
    else
      official_rec_date = payments&.first&.entries&.find_by(treasury_cashier_entries: { or_no: official_receipt})&.or_date
      official_rec_date = nil ? "-" : official_rec_date
    end
  end

  def or_date_mis
  end



  def editable_by_mis?(current_user)
    (current_user.userable_type == "Employee" && current_user.userable.department_id == 15) && !self.instance_of?(BatchRemit) && self.pending?
  end


  ransacker :agreement_cooperative_name do
    Arel.sql(
      "(SELECT cooperatives.name FROM cooperatives " \
      "INNER JOIN agreements ON agreements.cooperative_id = cooperatives.id " \
      "WHERE agreements.id = group_remits.agreement_id)"
    )
  end

  def self.authorizable_ransackable_associations
    ["reference_receipt"]
  end

  def self.ransackable_attributes(auth_object = nil)
   super + ["name", "official_receipt", "id"]
  end

  def self.ransackable_attributes(auth_object = nil)
    super + ['agreement_cooperative_name']
  end

  def self.ransackable_associations(auth_object = nil)
    super + ["loan_batches", "batches"]
  end


  def or_number
    self.official_receipt
  end

  def or_no_treasury
    cashier_entries.first&.or_no
  end

  def searchable_or_no
    is_old_process ? official_receipt : or_no_treasury
  end

  def update_encoded_batches_to_for_review
    batches.encoded.update(insurance_status: :for_review)
    batches.includes(:batch_dependents).each {|batch|
      next unless batch.batch_dependents.present?

      batch.batch_dependents.encoded.update(insurance_status: :for_review)
    }
  end

  def with_deficiency?
    batches.where(payment_category: :under_payment)
      .or(batches.where(payment_category: :over_payment))
      .or(batches.where(birthdate: Batch::DEFAULT_DATE_NO_BDAY))
      .or(batches.where(age: ..agreement.get_rate_min_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY))
      .or(batches.where(age: agreement.get_rate_max_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY))
      .present? # || batches.select { |batch| batch.coop_member.check_5m_coverages }.present?
  end

  def total_loan_amount(type)
    case type
    when "all"
      batches.sum(:loan_amount)
    when "psheet"
      batches.where(insurance_status: [:approved, :pending]).sum(:loan_amount)
    when "approved"
      batches.where(insurance_status: :approved).sum(:loan_amount)
    when "denied"
      batches.where(insurance_status: :denied).sum(:loan_amount)
    when "pending"
      batches.where(insurance_status: :pending).sum(:loan_amount)
    when "over"
      batches.where(payment_category: :over_payment).sum(:loan_amount)
    when "under"
      batches.where(payment_category: :under_payment).sum(:loan_amount)
    when "reconsidered"
      batches.where(insurance_status: :reconsidered).sum(:loan_amount)
    end


  end

  def total_unused_prem(type)
    return 0 unless agreement.plan.acronym == "LPPI"

    filtered_batches = case type
                          when "all"
                            batches
                          when "psheet"
                            batches.where(insurance_status: [:approved, :pending])
                          when "approved"
                            batches.where(insurance_status: :approved)
                          when "denied"
                            batches.where(insurance_status: :denied)
                          when "pending"
                            batches.where(insurance_status: :pending)
                          when "reconsidered"
                            batches.where(insurance_status: :reconsidered)
                          when "over"
                            batches.where(payment_category: :over_payment)
                          when "under"
                            batches.where(payment_category: :under_payment)
                        end

    compute_unused_premium(filtered_batches)
  end

  def total_premium_paid(type)
    # unused = agreement.plan.acronym == "LPPI" ? total_unused_prem(type) : 0
    # total_premium_due(type) - (total_coop_comm(type) + unused)
    total_premium_due(type, paid: true)
  end

  def total_premium_due(type, paid: false)
    filtered_batches = case type
    when "all"
      # batches.pluck(:premium, :grace_period_prem).map(&:sum).sum
      # batches.map { |batch| batch.premium.to_f + batch.try(:grace_period_prem).to_s.to_f }.sum
      batches
    when "psheet"
      # batches.where(insurance_status: [:approved, :pending]).pluck(:premium, &:grace_period_prem).map(&:sum).sum
      batches.where(insurance_status: [:approved, :pending])
    when "approved"
      batches.where(insurance_status: [:approved, :reconsidered])
    when "denied"
      batches.where(insurance_status: :denied)
    when "pending"
      batches.where(insurance_status: :pending)
    when "over"
      batches.where(payment_category: :over_payment)
    when "under"
      batches.where(payment_category: :under_payment)
    when "reconsidered"
      batches.where(insurance_status: :reconsidered)
    when "net"
      batches.approved
    end

    filtered_batches = filtered_batches.joins(invoice: :payment_receipts).where(payment_receipts: {status: :posted}) if paid

    if type == "net"
      filtered_batches.sum(:premium_due) + filtered_batches.sum(:grace_period_prem) - filtered_batches.sum(:coop_sf_amount)
    else
      filtered_batches.map { |batch| batch.system_premium.to_f + batch.try(:grace_period_prem).to_s.to_f }.sum
    end

    if self.type == "LoanInsurance::GroupRemit"
      prem = 0.0
      coop_sf = 0.0
      # unused = 0
      filtered_batches.each do |batch|
        chosen_prem = batch.adjusted_prem.to_d > 0 ? batch.adjusted_prem.to_d : batch.system_premium.to_d
        prem += chosen_prem.round(2)
        # coop_sf += batch.adjusted_coop_sf > 0 ? batch.adjusted_coop_sf : batch.coop_sf_amount.to_s.to_f
        # unused += batch.adjusted_unuse > 0 ? batch.adjusted_unuse : batch.unused.to_s.to_f
      end

      # return prem - coop_sf
      return prem
    else
      filtered_batches.sum(:premium)
    end

  end

  def production_premium
    prem = 0
    batches.each do |batch|
      if is_old_process?
        prem += batch.adjusted_prem.to_d > 0 ? batch.adjusted_prem.to_d : batch.premium.to_d
      else
        prem += batch.adjusted_prem.to_d > 0 ? batch.adjusted_prem.to_d : batch.system_premium.to_d
      end
    end
    prem
  end

  def total_premium(status = nil)
    if type == "LoanInsurance::GroupRemit"
      scope = batches
      scope = scope.send(status) if status.present? && status != "psheet"
      prem = 0

      scope.each do |batch|
        chosen_prem = batch.adjusted_prem.to_d > 0 ? batch.adjusted_prem.to_d : batch.system_premium.to_d
        prem += chosen_prem.round(2)
      end

    prem
  else
      scope = batches
      scope = scope.send(status) if status.present? && status != "psheet"
      scope.sum(:premium)
    end
  end

  def total_premium_old(status = nil)

    if type == "LoanInsurance::GroupRemit"
      scope = batches
      scope = scope.send(status) if status.present?
      prem = 0

      scope.each do |batch|
        prem += batch.premium
      end

      prem
    end

  end

  def summary_prem_paid(status = nil)
    if is_old_process?
      scope = batches
      scope = scope.send(status) if status.present?
      scope.sum(:premium_due) - scope.sum(:coop_sf_amount)
    end
  end

  def summary_prem_due(status = nil, paid_batches: {})
  scope = paid_batches.present? ? paid_batches : batches
  scope = scope.send(status) if status.present?
  batch_without_system_prem = scope.where("system_premium <= 0").or(scope.where(system_premium: nil))


  scope.sum do |batch|
    if batch.adjusted_prem.present? && batch.adjusted_prem > 0
      batch.adjusted_prem.to_d.round(2)
    elsif batch.system_premium.present? && batch.system_premium > 0
      batch.system_premium.to_d.round(2)
    else
      batch.premium.to_d.round(2)
    end
  end
end



  def old_process_gross_premium
    batches.sum(:premium)
  end


  def total_coop_comm(type)
    filtered_batches = case type
    when "all"
      batches#.sum(:coop_sf_amount)
    when "psheet"
      batches.where(insurance_status: [:approved, :pending])#.sum(:coop_sf_amount)
    when "approved"
      batches.where(insurance_status: :approved)#.sum(:coop_sf_amount)
    when "denied"
      batches.where(insurance_status: :denied)#.sum(:coop_sf_amount)
    when "pending"
      batches.where(insurance_status: :pending)#.sum(:coop_sf_amount)
    when "over"
      batches.where(payment_category: :pending)#.sum(:coop_sf_amount)
    when "under"
      batches.where(payment_category: :under)#.sum(:coop_sf_amount)
    when "reconsidered"
      batches.where(insurance_status: :reconsidered)
    end

    if self.type == "LoanInsurance::GroupRemit"
      coop_sf = 0
      filtered_batches.each do |batch|
        chosen_coop_sf = batch.adjusted_coop_sf.to_d > 0 ? batch.adjusted_coop_sf.to_d : batch.coop_sf_amount.to_d
        chosen_coop_sf = batch.send(:calculate_service_fee, batch.rate.coop_sf, batch.system_premium) if batch.under_payment? && batch.group_remit.is_old_process?
        coop_sf += chosen_coop_sf.round(2)
      end

      coop_sf
    else
      filtered_batches.sum(:coop_sf_amount)
    end
  end

  def coop_comm_system_prem
  # coop_sf = 0

  # batches.each do |b|
  #   # coop_sf += b.system_premium.to_f * (b.rate&.coop_sf&.to_f / 100)
  #   coop_sf += b.coop_sf_amount.to_s.to_f
  # end

  # coop_sf
  if type == "LoanInsurance::GroupRemit"
    coop_sf = 0
    batches.each do |batch|
      chosen_coop_sf = batch.adjusted_coop_sf.to_d > 0 ? batch.adjusted_coop_sf.to_d : batch.coop_sf_amount.to_d
      chosen_coop_sf = batch.send(:calculate_service_fee, batch.rate.coop_sf, batch.system_premium) if batch.under_payment? && batch.group_remit.is_old_process?
      coop_sf += chosen_coop_sf.round(2)
    end
    coop_sf
  else
    batches.sum(:coop_sf_amount)
  end

  # batches.sum(:coop_sf_amount)
end

  def total_excess(type)
    case type
    when "all"
      batches.sum(:excess)
    when "approved"
      batches.where(insurance_status: :approved).sum(:excess)
    when "denied"
      batches.where(insurance_status: :denied).sum(:excess)
    when "pending"
      batches.where(insurance_status: :pending).sum(:excess)
    end
  end

  def total_net_premium(type)
    # filtered_batches = case type
    # when "all" then batches
    # when "psheet" then batches.where(insurance_status: [:approved, :pending])
    # when "approved" then batches.where(insurance_status: :approved)
    # when "denied" then batches.where(insurance_status: :denied)
    # when "pending" then batches.where(insurance_status: :pending)
    # when "over" then batches.where(payment_category: :over)
    # when "under" then batches.where(payment_category: :under)
    # when "reconsidered" then batches.where(insurance_status: :reconsidered)
    # end

    # if self.type == "LoanInsurance::GroupRemit"
    #   prem = 0.0
    #   coop_sf = 0.0
    #   unused = 0.0
    #   initial_unused = 0.0

    #   filtered_batches.each do |batch|
    #     chosen_prem = if batch.adjusted_prem.to_d > 0
    #                     batch.adjusted_prem.to_d
    #                   elsif batch.system_premium.to_d > 0
    #                     batch.system_premium.to_d
    #                   else
    #                     batch.premium.to_d
    #                   end

    #     chosen_coop_sf = batch.adjusted_coop_sf.to_d > 0 ? batch.adjusted_coop_sf : batch.coop_sf_amount
    #     coop_sf += chosen_coop_sf.to_f.round(2)  # FIXED: use += here
    #     initial_unused = batch.adjusted_unuse.to_d > 0 ? batch.adjusted_unuse : batch.unused
    #     final_unuse = (initial_unused.to_d - batch.excess.to_d) < 0 ? 0 : (initial_unused.to_d - batch.excess.to_d)
    #     chosen_prem = (chosen_prem.to_d - initial_unused.to_d) < 0 ? 0 : chosen_prem
    #     unused  += final_unuse if chosen_prem > 0
    #     prem += chosen_prem
    #   end

    # result = prem - coop_sf - unused
    # result
    # else
    #   filtered_batches.sum(:premium) - filtered_batches.sum(:coop_sf_amount)
    # end
    # case type
    # when "all"
    #   batches.select('SUM(premium_due - coop_sf_amount) as total').first.total || 0
    # when "psheet"
    #   batches.where(insurance_status: [:approved, :pending]).select('SUM(premium_due - coop_sf_amount) as total').first.total || 0
    # when "approved"
    #   batches.where(insurance_status: :approved).select('SUM(premium_due - coop_sf_amount) as total').first.total || 0
    # when "denied"
    #   batches.where(insurance_status: :denied).select('SUM(premium_due - coop_sf_amount) as total').first.total || 0
    # when "pending"
    #   batches.where(insurance_status: :pending).select('SUM(premium_due - coop_sf_amount) as total').first.total || 0
    # when "over"
    #   batches.where(payment_category: :pending).select('SUM(premium_due - coop_sf_amount) as total').first.total || 0
    # when "under"
    #   batches.where(payment_category: :under).select('SUM(premium_due - coop_sf_amount) as total').first.total || 0
    # end

    self.total_premium(type) - self.total_unused_prem(type) - self.total_coop_comm(type)
  end

  def get_filtered_batches(type=nil)
    case type
    when "under"
      batches.where(payment_category: :under_payment)
    when "over"
      batches.where(payment_category: :over_payment)
    when "no_bday"
      batches.where(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
    when "under_age"
      batches.where(age: ..agreement.get_rate_min_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
    when "over_age"
      batches.where(age: agreement.get_rate_max_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
    when "denied"
      batches.where(insurance_status: :denied)
    when "reconsider"
      batches.where(insurance_status: :reconsidered)
    when "fme"
      batches.select { |batch| batch.coop_member.check_5m_coverages }
    else
      batches
    end
  end

  def self.for_underwriting_process(agreements, year)
    self.joins(agreement: :cooperative)
        .left_joins(:loan_batches)
        .left_joins(batch_group_remits: :batch)
        .where(agreements: agreements)
        .where(status: 1)
        .where("group_remits.or_date IS NULL OR EXTRACT(YEAR FROM group_remits.or_date) = ?", year)
        .count("DISTINCT group_remits.id")
  end

  def branch_status_for(coop_branch_id)
    coop_input_statuses.find_by(coop_branch_id: coop_branch_id)&.status
  end

  def detach_reference_receipt(ref_receipt_id)
    reference_receipt_group_remits.where(reference_receipt_id: ref_receipt_id).destroy_all
  end

  private

  def compute_unused_premium(batches)
    unused_prem = 0

    batches.each do |batch|
      next if batch.id.nil?
      chosen_prem = if batch.adjusted_prem.to_d > 0
                      batch.adjusted_prem.to_d
                    elsif batch.system_premium.to_d > 0
                      batch.system_premium.to_d
                    else
                      batch.premium.to_d
                    end

      unused = batch.adjusted_unuse.present? && batch.adjusted_unuse > 0 ? batch.adjusted_unuse.to_d : batch.unused.to_d
        
      if unused.to_d > chosen_prem.to_d
        unused_prem += chosen_prem
      else
        unused_prem += unused
      end
    end

    unused_prem
  end

  def delete_associated_batches
    batches.each do |batch|
      agreement = self.agreement
      coop_member = batch.coop_member
      agreement.coop_members.delete(coop_member) if batch.status == "recent"
      batch.batch_group_remits.destroy_all
      batch.destroy!
    end
  end

  def batch_remit
    BatchRemit.find(self.batch_remit_id)
  end

  def check_if_unique_name
    if self.type == "LoanInsurance::GroupRemit" and LoanInsurance::GroupRemit.exists?(name: name, agreement: agreement)
      splitted_name = name.split("-")
      self.name = "#{plan_acronym.upcase}-#{Date.today.strftime('%m%d%y')}-#{splitted_name.last.to_i.next.to_s}"
      save!
    end
  end

  def self.gyrt_remit(agent)

    agent_gyrt_agreements = Agreement.gyrts.where(agent: agent)

    self.where(agreement: @agent_gyrt_agreements, type: "Remittance")

  end

  def self.lppi_group_remits(agreement)
    GroupRemit.loan_remits
              .joins(:loan_batches)
              .where(agreement: agreement)
  end

end
