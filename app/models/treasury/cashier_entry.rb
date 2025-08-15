class Treasury::CashierEntry < ApplicationRecord
  include MeiliSearch::Rails
  extend Pagy::Meilisearch

  attr_accessor :dummy_payee, :dummy_entry_type, :product_check, :vat_check, :discount_check, :view_agent, :view_plan,
                :request_id, :nl_id, :req_id, :ref_no, :ref_date

  before_save :format_or_no, :set_agreement
  before_validation :unique_or_no, :set_net_amount, :check_computation# , :set_fields
  after_save :reindex_if_receipts_changed
  after_destroy :remove_from_index

  validates :coop_branch, presence: true, if: -> { plan.present? && self.life? }
  validates_presence_of :or_no, :or_date, :amount, :branch_id,
                        :particulars, :employee_id, :product_category, :deposit, :amount, :discount,
                        :withholding_tax, :unuse, :service_fee, :vat, :vatable_amount, :vat_exempt, :zero_rated, :global_entriable
  validates_numericality_of :deposit, :amount, :discount, :withholding_tax, :unuse,
                            :service_fee, :vat, :vatable_amount, :vat_exempt, :zero_rated, greater_than_or_equal_to: 0

  enum status: { pending: 0, posted: 1, cancelled: 2, for_approval: 3, for_cancellation: 4 }
  enum product_category: { life: 0, nonlife: 1}

  belongs_to :treasury_account, class_name: 'Treasury::Account', optional: true
  belongs_to :branch
  belongs_to :employee, optional: true
  belongs_to :editor, class_name: 'User', optional: true
  belongs_to :agent, optional: true
  belongs_to :entriable, polymorphic: true, optional: true
  belongs_to :agreement, optional: true
  belongs_to :plan, optional: true
  belongs_to :group_remit, optional: true
  belongs_to :coop_branch, optional: true

  has_many :bills, class_name: 'Treasury::BillingStatement', dependent: :destroy
  has_many :general_ledgers, as: :ledgerable, dependent: :destroy
  has_many :transmittable_ors, as: :transmittable, inverse_of: :transmittable
  has_many :transmittals, through: :transmittable_ors
  has_many :batches, foreign_key: 'invoice_id'
  has_many :loan_batches, class_name: 'LoanInsurance::Batch', foreign_key: 'invoice_id'
  belongs_to :payment_receipt, optional: true
  has_many :payments, foreign_key: 'invoice_id'
  has_many :invoice_receipts, dependent: :destroy, class_name: 'Treasury::InvoiceReceipt', foreign_key: 'invoice_id'
  has_many :payment_receipts, through: :invoice_receipts
  has_many :remarks, as: :remarkable, dependent: :destroy

  # aknowledgement receipt
  has_many :reference_receipt_group_remits, dependent: :destroy, class_name: 'ReferenceReceiptGroupRemit', foreign_key: 'referencable_id'
  has_many :reference_receipts, through: :reference_receipt_group_remits, source: :reference_receipt

  has_one :invoice_request_tracker, class_name: 'InvoiceRequestTracker', foreign_key: 'invoice_id', dependent: :destroy

  ORS = Treasury::CashierEntry.all.to_a

  # * Meilisearch * #
  meilisearch do
    attribute :id, :created_at, :or_no, :policy_number, :or_date, :branch_id, :entriable_type, :entriable_id, :employee_id,
              :has_payment_receipts

    attribute :product_category do
      product_category_before_type_cast # returns integer
    end

    attribute :status do
      status_before_type_cast # returns integer
    end

    attribute :payor_name do
      entriable.try(:name)
    end

    # Add numeric version of OR number for flexible searching
    attribute :or_no_numeric do
      or_no.to_i.to_s if or_no.present?
    end

    searchable_attributes [:or_no, :or_no_numeric, :policy_number, :payor_name]
    sortable_attributes [:or_no, :or_date]
    filterable_attributes [:or_date, :product_category, :status, :branch_id, :employee_id, :has_payment_receipts]
    ranking_rules ['sort', 'words', 'proximity', 'attribute', 'typo','exactness']
  end

  # Custom method to determine if invoice has payment receipts
  # This matches the logic of the without_receipts scope
  def has_payment_receipts
    invoice_receipts.exists?
  end

  # Class method to search invoices without payment receipts
  def self.search_without_payment_receipts(query = '*', options = {})
    # Match dashboard logic: only posted status and without payment receipts
    base_filter = "has_payment_receipts = false AND status = #{statuses[:posted]}"

    if options[:filter].present?
      combined_filter = "#{base_filter} AND #{options[:filter]}"
    else
      combined_filter = base_filter
    end

    pagy_search(query, options.merge(filter: combined_filter))
  end

  # Class method to search invoices with payment receipts
  def self.search_with_payment_receipts(query = '*', options = {})
    base_filter = 'has_payment_receipts = true'

    if options[:filter].present?
      combined_filter = "#{base_filter} AND #{options[:filter]}"
    else
      combined_filter = base_filter
    end

    pagy_search(query, options.merge(filter: combined_filter))
  end

  # * Scopes * #
  scope :by_status, ->(status) { where(status: status) if status.present? }
  scope :by_employee, ->(employee) {
    employee = Employee.find(employee) if employee.present?
    if employee.present?
      if employee.user.head?
        all
      else
        where(employee: employee)
      end
    end
  }
  scope :by_branch, -> (branch = nil) { where(branch: branch) if branch.present? }
  scope :commissionable, ->{ joins(:agent).where.not(agent_com: 0) }
  scope :for_branch_filtered, ->(branch, date_from, date_to) {
    includes(:agent, :plan)
    .where(or_date: date_from..date_to, branch: branch)
    .where('plan_id IS NOT NULL OR insurance = ?', true)
  }
  scope :within_date_range, ->(date_from, date_to) {
    where(created_at: date_from&.to_date&.beginning_of_day..date_to&.to_date&.end_of_day)
  }
  scope :within_or_date, ->(date_from, date_to) {
    where(or_date: date_from&.to_date&.beginning_of_day..date_to&.to_date&.end_of_day)
  }
  scope :for_mis_encoding, ->(employee_id = nil) {
    posted.includes(:agreement)
    .where.not(or_no: GroupRemit.pluck(:official_receipt))
    .where.not(plan_id: nil)
  }
  scope :without_receipts, -> {
    where.not(status: :cancelled)
    .left_joins(:invoice_receipts)
    .where(invoice_receipts: { id: nil })
  }

  scope :with_payment_receipts, -> (date_from, date_to) {
    return joins(:payment_receipts).where(payment_receipts: {status: :posted}) if (date_from.nil? || date_to.nil?) || (date_from.empty? || date_to.empty?)

    joins(:payment_receipts)
    .where(payment_receipts: {deposit_date: date_from..date_to, status: :posted})
  }

  scope :by_plan, ->(plan_id) {
    return if plan_id.blank?

    if plan_id == 'gyrt'
      joins(agreement: :plan).where(plans: { plan_type: :gyrt })
    else
      joins(agreement: :plan).where(plans: { id: plan_id })
    end
  }


  scope :by_agent, -> (agent_id, category_id) {
    return if agent_id.nil? #|| agent_id.empty?
    start_date = Date.new(2025, 7, 1)
    where(agent: Agent.find(agent_id), product_category: category_id, or_date: start_date..Date.today.end_of_month)
  }


  # * Class Methods *#

  def self.last_or_series(branch)
    receipts = by_branch(branch)

    if receipts.present?
      receipts.last.or_no.to_i + 1
    else
      1
    end
  end

  def self.payment_enum_value(key)
    key = key.to_sym
    payment_types[key] if payment_types.key?(key)
  end

  def self.receipt_book_pdf(employee_id, date_from, date_to, type)
    Reports::BooksPdfJob.perform_async(employee_id, date_from, date_to, type)
  end

  def self.get_cashier_entry(or_no, cooperative)
    find_by(or_no: or_no, entriable: cooperative)
  end

  def self.check_ors_agreement(agreement)
    where(entriable: agreement.cooperative, plan: agreement.plan, agreement: nil).count
  end

  def self.get_ors(agreement)
    where(entriable: agreement.cooperative, plan: agreement.plan, agreement: nil)
  end

  # * Insance Methods *#

  def to_s
    self.or_no
  end

  def plan_acronym
    self.agreement.plan.try(:acronym) || '-'
  end

  def comm_type
    agreement&.comm_type&.gsub(' Commission', '')&.upcase || '-'
  end

  def entry_type
    'ce'
  end

  def set_net_amount
    self.net_amount = amount.to_f - discount.to_f - withholding_tax.to_f - unuse.to_f - service_fee.to_f
  end

  def for_transmittal
    "#{self.or_no} - #{entriable}"
  end

  def reference
    self.or_no
  end

  def remittance_code
    if self.nonlife?
      self.policy_number
    else
      ['Remittance', 'LoanInsurance::GroupRemit'].include?(self.entriable_type) ? self.entriable.name : ''
    end
  end

  def global_entriable
    self.entriable.to_global_id if self.entriable.present?
  end

  def global_entriable=(entriable)
    self.entriable = GlobalID::Locator.locate entriable
  end

  def coop
    if remittance?
      # agreement.present? ? agreement.cooperative : entriable.agreement.cooperative
      agreement.present? ? agreement.cooperative : entriable.agreements.first.cooperative
    elsif nonlife?
      invoice_request_tracker.present? ? invoice_request_tracker.trackable : entriable
    else
      entriable
    end
  end

  def payor_name
    if nonlife? && invoice_request_tracker.present?
      entriable.policyholder_name
    else
      coop.name
    end
  end

  def payor_tin
    if nonlife? && invoice_request_tracker.present?
      entriable.tin
    else
      coop.tin
    end
  end

  def payor_address
    if nonlife? && invoice_request_tracker.present?
      entriable.get_address
    else
      coop.get_address
    end
  end

  def remittance_name
    if remittance?
      entriable.name
    else
      'None'
    end
  end

  def show_agent
    agreement.try(:agent) || entriable.try(:payable).try(:agreement).try(:agent) || agent || 'None'
  end

  def total_amount
    # if remittance? && !entriable.payable.mis_entry?
    #   entriable.payable.gross_premium
    # else
    #   amount
    # end
    amount
  end

  def for_nonlife?
    entriable_type == 'Nonlife::InvoiceRequest'
  end

  def check_if_mis_encoded
    agreement&.group_remits&.find_by(group_remits: { official_receipt: self.or_no})
  end

  def set_agreement
    if remittance? && !self.posted?
      self.agreement = entriable.try(:agreement) || entriable.agreements.find_by(plan: self.plan)
      self.agent = agreement.agent

      compute_agent_commission if entriable.try(:agreement)
    end
  end

  # def compute_gyrt_commission
  #   self.agent_com = if self.agreement.comm_type == 'Net Commission'
  #                     (self.net_amount * self.agreement.agent_sf) / 100
  #                   else
  #                     (self.amount * self.agreement.agent_sf) / 100
  #                   end

  #   self.commission_rate = self.agreement.agent_sf
  # end

  def compute_agent_commission
    return if self.agreement.nil?

    agent_com_percentage = if self.agreement&.loan_rates&.present?
                             if self.overage_premium? || self.particulars.downcase.include?('overage')
                               self.agreement.loan_rates.order(max_age: :desc).first&.agent_sf.to_f
                             else
                               self.agreement.loan_rates.order(min_age: :desc).first&.agent_sf.to_f
                             end
                           else
                             self.agreement.agent_sf.to_f
                           end

    self.agent_com = if ['Cooperative', 'Payee'].include?(self.entriable.class.name)
                       (self.deposit * (agent_com_percentage / 100)).to_d
                     else
                       self.entriable.agent_commission_without_ors
                     end
  end

  def amount_to_words
    # Convert the integer part to words
    integer_part_words = deposit.to_i.to_words
    # Convert the decimal part to words
    decimal_part = (deposit.modulo(1) * 100).to_i
    # Format the result
    "#{integer_part_words.titleize} Pesos and #{decimal_part}/100 only"
  end

  # * Conditional Methods *#

  def is_for_lppi?
    agreement&.plan&.acronym == 'LPPI'
  end

  def is_for_gyrt?
    ['GYRT', 'GYRTFR', 'GYRTBR'].include?(agreement&.plan&.acronym)
  end

  def remittance?
    (self.entriable_type == 'Remittance' || self.entriable_type == 'LoanInsurance::GroupRemit' || self.plan.present?) && !self.nonlife?
  end

  def manual?
    !(self.entriable_type == 'LoanInsurance::GroupRemit' || self.entriable_type == 'Remittance')
  end

  private
  def reindex_if_receipts_changed
    # Reindex if receipts association might have changed
    # Check invoice_receipts since has_payment_receipts uses invoice_receipts.exists?
    current_receipts_count = invoice_receipts.count
    index! if saved_changes.any? || current_receipts_count != @previous_receipts_count
    @previous_receipts_count = current_receipts_count
  end

  def self.ransackable_attributes(auth_object = nil)
    ['or_no']
  end

  def self.ransackable_associations(auth_object = nil)
    ['agent', 'agreement', 'payment_receipt', 'plan', 'remarks']
  end

  def check_computation
    # if deposit != net_amount
    #   errors.add(:deposit, "")
    #   errors.add(:amount, "")
    #   errors.add(:discount, "") unless discount.to_s.to_f.zero?
    #   errors.add(:withholding_tax, "") unless withholding_tax.to_s.to_f.zero?
    #   errors.add(:unuse, "") unless unuse.to_s.to_f.zero?
    #   errors.add(:service_fee, "") unless service_fee.to_s.to_f.zero?
    #   errors.add(:vat, "") unless vat.to_s.to_f.zero?
    #   errors.add(:vatable_amount, "") unless vatable_amount.to_s.to_f.zero?
    #   errors.add(:vat_exempt, "") unless vat_exempt.to_s.to_f.zero?
    #   errors.add(:zero_rated, "") unless zero_rated.to_s.to_f.zero?
    # end
  end

  def format_or_no
    self.or_no = sprintf('%06d', self.or_no.to_i) # "00001"
  end

  def unique_or_no
    if self.new_record?
      if Treasury::CashierEntry.where(status: :posted, vatable: self.vatable, or_no: self.or_no, branch: self.branch).present?
        errors.add(:or_no, 'has already been taken')
      end
    end
  end

  def set_fields
    self.amount = 0 if self.amount.nil?
    self.discount = 0 if self.discount.nil?
    self.withholding_tax = 0 if self.withholding_tax.nil?
    self.unuse = 0 if self.unuse.nil?
    self.service_fee = 0 if self.service_fee.nil?
    self.branch = self.employee.branch

    unless self.vatable?
      self.vat_exempt = 0
      self.zero_rated = 0
      self.vatable_amount = 0
      self.vat = 0
    end
  end

  def check_coop_branch
    if coop_branch.present? and (coop_branch.cooperative != entriable || entriable.instance_of?(Payment))
      self.coop_branch = nil
    end
  end

  def self.gyrt_payments(agreement)
    self.joins(:payment_receipts)
        .where(agreement: agreement)
        .where(entriable_type: 'Remittance')
        .where("payment_receipts.status = ?", "1")
        .where('YEAR(or_date) = ?', Date.today.year)
        .group('treasury_cashier_entries.id')
        .select('treasury_cashier_entries.*, SUM(payment_receipts.amount) AS total_payments')
  end


  def self.compute_gyrt_agent_sf(agreement, year)

    old_process_sf = GroupRemit
                            .joins(agreement: :cooperative)
                            .left_joins(:batches)
                            .where(agreement: agreement)
                            .where('EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?', year)
                            .where(group_remits: { status: 4 })
                            .sum('batches.agent_sf_amount') || 0

    new_process_sf = self.where(agreement: agreement)
                          .where(entriable_type: 'Remittance')
                          .where('YEAR(or_date) = ?', year)
                          .joins(:payment_receipts)
                          .sum(:agent_com)

    new_process_sf + old_process_sf

  end


  def self.lppi_payments(agreement)
    self.joins(:payment_receipts)
        .where(agreement: agreement)
        .where(entriable_type: 'LoanInsurance::GroupRemit')
        .where('YEAR(or_date) = ?', Date.today.year)
        .where("payment_receipts.status = ?", "1")
        .group('treasury_cashier_entries.id')
        .select('treasury_cashier_entries.*, SUM(payment_receipts.amount) AS total_payments')
  end



  def self.total_old_process(agreement, year)

    entries = total_life_collection_receipts(agreement, year)
    # 👇 merge both IDs here
    group_remit_ids_with_cashier =
      entries.pluck(:entriable_id).uniq

    total_old_remits = GroupRemit.joins(agreement: :cooperative)
                                 .where(agreement: agreement)
                                 .where("EXTRACT(YEAR FROM group_remits.or_date) = ?", year)
                                 .where(group_remits: { status: 4 })
                                 .where.not(id: group_remit_ids_with_cashier)

    total_old_remits
  end

  def self.total_sii_premium_old(agreement, year)
    sii_plan = Plan.find_by(name: 'SAVINGS INCENTIVE INSURANCE')

    sii = total_old_process(agreement, year)
          .joins(:loan_batches)
          .where("agreements.plan_id = ?", sii_plan.id)
          .sum("CASE WHEN adjusted_prem > 0 THEN adjusted_prem ELSE premium END")
    end


  def self.total_lppi_premium_old(agreement, year)
    lppi_plan = Plan.find_by(name: 'LOAN PAYMENT PROTECTION INSURANCE')

    lppi = total_old_process(agreement, year)
            .joins(:loan_batches)
            .where("agreements.plan_id = ?", lppi_plan.id)
            .sum("CASE WHEN adjusted_prem > 0 THEN adjusted_prem ELSE premium END")
  end

  def self.total_gyrt_premium_old(agreement, year)
    total_old_process(agreement, year)
    .joins(:batches)
    .sum(:premium)
  end

  def self.total_gbliss_premium_old(agreement, year)
    gbliss_plan = Plan.find_by(name: 'GROUP BASIC LIFE INSURANCE SECURITY SYSTEM')
    
    gbliss = total_old_process(agreement, year)
                              .joins(:batches)
                              .where("agreements.plan_id = ?", gbliss_plan.id)
                              .sum(:premium)

  end

  def self.total_sip_premium_old(agreement, year)
    sip_plan = Plan.find_by(name: 'STUDENT INSURANCE PLAN')
    
    sip = total_old_process(agreement, year)
                              .joins(:batches)
                              .where("agreements.plan_id = ?", sip_plan.id)
                              .sum(:premium)

  end

  def self.total_koopamilya_premium_old(agreement, year)
    koopamilya_plan = Plan.find_by(name: 'KOOPAMILYA')
    
    koopamilya = total_old_process(agreement, year)
                              .joins(:batches)
                              .where("agreements.plan_id = ?", koopamilya_plan.id)
                              .sum(:premium)

  end

  def self.total_yes_premium_old(agreement, year)
    yes_plan = Plan.find_by(name: 'YOUTH ELDERLY SHIELD')
    
    yes = total_old_process(agreement, year)
                              .joins(:batches)
                              .where("agreements.plan_id = ?", yes_plan.id)
                              .sum(:premium)

  end


  def self.total_premium_old(agreement, year)
    lppi = total_lppi_premium_old(agreement, year)


    gyrt = total_gyrt_premium_old(agreement, year)

    sii = total_sii_premium_old(agreement, year)

    gbliss = total_gbliss_premium_old(agreement, year)

    sip = total_sip_premium_old(agreement, year)

    koopamilya = total_koopamilya_premium_old(agreement, year)

    yes = total_yes_premium_old(agreement, year)

    total = lppi + gyrt + sii + gbliss + sip + koopamilya + yes

    total

  end

  def self.total_sii_premium_new(agreement, year)
    sii_plan = Plan.find_by(name: 'SAVINGS INCENTIVE INSURANCE')

    lppi = total_life_collection_receipts(agreement, year)

    result = lppi
                  .where(entriable_type: "LoanInsurance::GroupRemit")
                  .joins("INNER JOIN group_remits gr2 ON treasury_cashier_entries.entriable_id = gr2.id")
                  .joins("INNER JOIN agreements ON agreements.id = group_remits.agreement_id")
                  .where("agreements.plan_id = ?", sii_plan.id)
    result.sum(:amount)

  end


  def self.total_lppi_premium_new(agreement, year)
    lppi_plan = Plan.find_by(name: 'LOAN PAYMENT PROTECTION INSURANCE')

    lppi = total_life_collection_receipts(agreement, year)

    result = lppi
                .where(entriable_type: "LoanInsurance::GroupRemit")
                .joins("INNER JOIN group_remits gr2 ON treasury_cashier_entries.entriable_id = gr2.id")
                .joins("INNER JOIN agreements ON agreements.id = group_remits.agreement_id")
                .where("agreements.plan_id = ?", lppi_plan.id)

    result.sum(:amount)
  end

  def self.total_gyrt_premium_new(agreement, year)
    
    gyrt_plan = Plan.find_by(name: "GROUP YEARLY RENEWABLE TERM")

    gyrt = total_life_collection_receipts(agreement, year)

    result = gyrt
                .where(entriable_type: "Remittance")
                .joins("INNER JOIN group_remits gr2 ON treasury_cashier_entries.entriable_id = gr2.id")
                .joins("INNER JOIN agreements ON agreements.id = group_remits.agreement_id")
                .where("agreements.plan_id = ?", gyrt_plan.id)

    result.sum(:amount)

  end

  def self.total_gbliss_premium_new(agreement, year)

    gbliss_plan = Plan.find_by(name: 'GROUP BASIC LIFE INSURANCE SECURITY SYSTEM')

    gbliss = total_life_collection_receipts(agreement, year)

    result = gbliss.where(entriable_type: "Remittance")
                    .joins("INNER JOIN group_remits gr2 ON treasury_cashier_entries.entriable_id = gr2.id")
                    .joins("INNER JOIN agreements ON agreements.id = group_remits.agreement_id")
                    .where("agreements.plan_id = ?", gbliss_plan.id)

    result.sum(:amount)

  end

  def self.total_sip_premium_new(agreement, year)

    sip_plan = Plan.find_by(name: 'STUDENT INSURANCE PLAN')

    sip = total_life_collection_receipts(agreement, year)

    result = sip.where(entriable_type: "Remittance")
                    .joins("INNER JOIN group_remits gr2 ON treasury_cashier_entries.entriable_id = gr2.id")
                    .joins("INNER JOIN agreements ON agreements.id = group_remits.agreement_id")
                    .where("agreements.plan_id = ?", sip_plan.id)

    result.sum(:amount)

  end

  def self.total_koopamilya_premium_new(agreement, year)

    koopamilya_plan = Plan.find_by(name: 'KOOPAMILYA')

    koopamilya = total_life_collection_receipts(agreement, year)

    result = koopamilya.where(entriable_type: "Remittance")
                    .joins("INNER JOIN group_remits gr2 ON treasury_cashier_entries.entriable_id = gr2.id")
                    .joins("INNER JOIN agreements ON agreements.id = group_remits.agreement_id")
                    .where("agreements.plan_id = ?", koopamilya_plan.id)

    result.sum(:amount)

  end

  def self.total_yes_premium_new(agreement, year)

    yes_plan = Plan.find_by(name: 'YOUTH ELDERLY SHIELD')

    yes = total_life_collection_receipts(agreement, year)

    result = yes.where(entriable_type: "Remittance")
                    .joins("INNER JOIN group_remits gr2 ON treasury_cashier_entries.entriable_id = gr2.id")
                    .joins("INNER JOIN agreements ON agreements.id = group_remits.agreement_id")
                    .where("agreements.plan_id = ?", yes_plan.id)

    result.sum(:amount)

  end


  



  def self.compute_lppi_agent_sf(agreement, year)

    old_process_sf = GroupRemit
                      .joins(agreement: :cooperative)
                      .left_joins(:loan_batches)
                      .where(agreement: agreement)
                      .where('EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?', year)
                      .where(group_remits: { status: 4 })
                      .sum('loan_insurance_batches.agent_sf_amount') || 0

    new_process_sf = self.where(agreement: agreement)
                        .where(entriable_type: 'LoanInsurance::GroupRemit')
                        .where('YEAR(or_date) = ?', year)
                        .joins(:payment_receipts)
                        .sum('agent_com')

    new_process_sf + old_process_sf

  end


  def self.total_life_collection_receipts(agreement, year)
      joins(:invoice_receipts, :payment_receipts)
      .joins("INNER JOIN group_remits ON treasury_cashier_entries.entriable_id = group_remits.id")
      .where("group_remits.id IS NOT NULL")
      .where(entriable_type: ['LoanInsurance::GroupRemit', 'Remittance'])
      .where(agreement: agreement)
      .where.not(entriable_id: nil)
      .where("payment_receipts.status = ?", "1")
      .where("YEAR(payment_receipts.receipt_date) = ?", year)
      .order(Arel.sql("MONTH(payment_receipts.receipt_date) ASC")) # ✅ ok to order by what you grouped by
    end

  def self.total_life_collection_receipts_pending(agreement, year)
    Treasury::CashierEntry
      .left_joins(:invoice_receipts, :payment_receipts)
      .where(entriable_type: ['LoanInsurance::GroupRemit', 'Remittance'])
      .where(agreement: agreement)
      .where('YEAR(treasury_cashier_entries.or_date) = ?', year) # ✅ Filter by `or_date`
      .where('COALESCE(payment_receipts.status, 0) = 0')
      .where("YEAR(treasury_cashier_entries.or_date) = ?", year)
      .where("COALESCE(payment_receipts.status, 0) = 0")
  end




  def self.pending_agent_com(agreement, year)

    old_process_lppi_pending = GroupRemit
                      .joins(agreement: :cooperative)
                      .left_joins(:loan_batches)
                      .where(agreement: agreement)
                      .where('EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?', year)
                      .where(group_remits: { status: 1 })
                      .sum('loan_insurance_batches.agent_sf_amount') || 0

    old_process_gyrt_pending = GroupRemit
                           .joins(agreement: :cooperative)
                           .left_joins(:batches)
                           .where(agreement: agreement)
                           .where('EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?', year)
                           .where(group_remits: { status: 1 })
                           .sum('batches.agent_sf_amount') || 0



    new_process =  self.left_joins(:invoice_receipts, :payment_receipts)
       .where(agreement: agreement)
       .where('YEAR(treasury_cashier_entries.or_date) = ?', year) # ✅ Filter by or_date
       .where('COALESCE(payment_receipts.status, 0) = 0')
       .sum(:agent_com)

    new_process + old_process_gyrt_pending + old_process_lppi_pending
  end


  def self.has_cashier_entry(remit)
    where(entriable: remit).exists?
  end

  def self.collection_receipt(remit)
    where(entriable: remit).joins(:payment_receipts).pluck("payment_receipts.receipt_no").first
  end

  def self.invoice_no(remit)
    entry = find_by(entriable: remit)
    entry&.or_no # adjust this field name to match your schema
  end




end
