class Treasury::CashierEntry < ApplicationRecord
  include MeiliSearch::Rails
  extend Pagy::Meilisearch

  attr_accessor :dummy_payee, :dummy_entry_type, :product_check, :vat_check, :discount_check, :view_agent, :view_plan,
                :request_id, :nl_id, :req_id

  before_save :format_or_no, :set_agreement
  before_validation :unique_or_no, :set_net_amount, :check_computation# , :set_fields


  validates :coop_branch, presence: true, if: -> { plan.present? }
  validates_presence_of :or_no, :or_date, :amount, :branch_id,
                        :particulars, :global_entriable, :employee_id, :product_category, :deposit, :amount, :discount,
                        :withholding_tax, :unuse, :service_fee, :vat, :vatable_amount, :vat_exempt, :zero_rated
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

  has_one :invoice_request_tracker, class_name: 'InvoiceRequestTracker', foreign_key: 'invoice_id', dependent: :destroy

  ORS = Treasury::CashierEntry.all.to_a

  meilisearch do
    attribute :id, :created_at, :or_no, :policy_number, :or_date, :branch_id, :entriable_type, :entriable_id, :employee_id

    attribute :product_category do
      product_category_before_type_cast # returns integer
    end

    attribute :status do
      status_before_type_cast # returns integer
    end

    attribute :payor_name do
      entriable.try(:name)
    end

    searchable_attributes [:or_no, :policy_number, :payor_name]
    sortable_attributes [:or_date]
    filterable_attributes [:or_date, :product_category, :status, :branch_id, :employee_id]
    ranking_rules ['sort', 'words', 'typo', 'proximity', 'attribute', 'exactness']
  end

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


  scope :by_agent, -> (agent_id) {
    return if agent_id.nil? || agent_id.empty?

    where(agent: Agent.find(agent_id))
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

  def global_entriable
    self.entriable.to_global_id if self.entriable.present?
  end

  def global_entriable=(entriable)
    self.entriable = GlobalID::Locator.locate entriable
  end

  def coop
    if remittance?
      agreement.present? ? agreement.cooperative : entriable.agreement.cooperative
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
                       (self.deposit * agent_com_percentage).to_d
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
    self.entriable_type == 'Remittance' || self.entriable_type == 'LoanInsurance::GroupRemit' || self.plan.present?
  end

  private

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
<<<<<<< HEAD
        .where(entriable_type: "Remittance")
        .where("payment_receipts.status = ?", "1")
        .where("YEAR(or_date) = ?", Date.today.year)
        .group("treasury_cashier_entries.id")
        .select("treasury_cashier_entries.*, SUM(payment_receipts.amount) AS total_payments")
  end

=======
        .where(entriable_type: 'Remittance')
        .where('YEAR(or_date) = ?', Date.today.year)
        .group('treasury_cashier_entries.id')
        .select('treasury_cashier_entries.*, SUM(payment_receipts.amount) AS total_payments')
  end

  def self.compute_gyrt_premium(agreement, year)
    # New process: Get entries with receipts, grouped by month
    entries = self
      .gyrt_payments(agreement)
      .where('YEAR(treasury_cashier_entries.or_date) = ?', year)
      .group('MONTH(treasury_cashier_entries.or_date)')  # Group by month directly
      .select('MONTH(treasury_cashier_entries.or_date) AS month, SUM(treasury_cashier_entries.amount) AS total_sales')

    # Transform entries to a hash (month -> total_sales)
    receipts_by_month = entries.each_with_object({}) do |entry, hash|
      hash[entry.month] = entry.total_sales.to_d
    end

    # Old process: Get premiums from group remits NOT linked to cashier entries
    group_remit_ids_with_cashier = entries.pluck(:entriable_id)

    old_premiums_by_month = GroupRemit
      .joins(agreement: :cooperative)
      .left_joins(:batches)
      .where(agreement: agreement)
      .where('EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?', year)
      .where(group_remits: { status: 4, type: 'Remittance' })
      .where.not(id: group_remit_ids_with_cashier)
      .group(Arel.sql('MONTH(group_remits.or_date)'))
      .select(
        "MONTH(group_remits.or_date) AS month,
        COALESCE(SUM(batches.premium), 0) AS total_sales"
      )

    # Transform old premiums to a hash (month -> total_sales)
    old_premiums_by_month = old_premiums_by_month.each_with_object({}) do |entry, hash|
      hash[entry.month] = entry.total_sales.to_d
    end

    # Merge both monthly hashes
    monthly_totals = receipts_by_month.merge(old_premiums_by_month) do |month, new_sales, old_sales|
      new_sales + old_sales
    end

    # Now sum all monthly totals to get the final premium
    monthly_totals.values.sum
  end
>>>>>>> main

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
<<<<<<< HEAD
        .where(entriable_type: "LoanInsurance::GroupRemit")
        .where("YEAR(or_date) = ?", Date.today.year)
        .where("payment_receipts.status = ?", "1")
        .group("treasury_cashier_entries.id")
        .select("treasury_cashier_entries.*, SUM(payment_receipts.amount) AS total_payments")
  end



  def self.total_old_process(agreement, year)
=======
        .where(entriable_type: 'LoanInsurance::GroupRemit')
        .where('YEAR(or_date) = ?', Date.today.year)
        .group('treasury_cashier_entries.id')
        .select('treasury_cashier_entries.*, SUM(payment_receipts.amount) AS total_payments')
  end


  def self.compute_lppi_premium(agreement, year)
    # New process: Get entries with receipts, grouped by month
    entries = self
      .lppi_payments(agreement)
      .where('YEAR(treasury_cashier_entries.or_date) = ?', year)
      .group('MONTH(treasury_cashier_entries.or_date)')  # Group by month directly
      .select('MONTH(treasury_cashier_entries.or_date) AS month, SUM(treasury_cashier_entries.amount) AS total_sales')

    # Transform entries to a hash (month -> total_sales)
    receipts_by_month = entries.each_with_object({}) do |entry, hash|
      hash[entry.month] = entry.total_sales.to_d
    end

    # Old process: Get premiums from group remits NOT linked to cashier entries
    group_remit_ids_with_cashier = entries.pluck(:entriable_id)

    old_premiums_by_month = GroupRemit
      .joins(agreement: :cooperative)
      .left_joins(:loan_batches)
      .where(agreement: agreement)
      .where('EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?', year)
      .where(group_remits: { status: 4, type: 'LoanInsurance::GroupRemit' })
      .where.not(id: group_remit_ids_with_cashier)
      .group(Arel.sql('MONTH(group_remits.or_date)'))
      .select(
        "MONTH(group_remits.or_date) AS month,
        COALESCE(SUM(
          CASE
            WHEN loan_insurance_batches.adjusted_premium_due IS NOT NULL AND loan_insurance_batches.adjusted_premium_due > 0
            THEN loan_insurance_batches.adjusted_premium_due
            ELSE loan_insurance_batches.premium
          END
        ), 0) AS total_sales"
      )

    # Transform old premiums to a hash (month -> total_sales)
    old_premiums_by_month = old_premiums_by_month.each_with_object({}) do |entry, hash|
      hash[entry.month] = entry.total_sales.to_d
    end

    # Merge both monthly hashes
    monthly_totals = receipts_by_month.merge(old_premiums_by_month) do |month, new_sales, old_sales|
      new_sales + old_sales
    end

    # Now sum all monthly totals to get the final premium
    monthly_totals.values.sum
  end

  def self.total_old_process_count(agreement, year)
>>>>>>> main

    entries = self
      .lppi_payments(agreement)
      .where('YEAR(treasury_cashier_entries.or_date) = ?', year)
      .group('MONTH(treasury_cashier_entries.or_date)')  # Group by month directly
      .select('MONTH(treasury_cashier_entries.or_date) AS month, SUM(treasury_cashier_entries.amount) AS total_sales')

    group_remit_ids_with_cashier = entries.pluck(:entriable_id)


<<<<<<< HEAD
      total_old_remits = GroupRemit.joins(agreement: :cooperative)
                                   .where(agreement: agreement)
                                   .where("EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?", year)
                                   .where(group_remits: { status: 4})
                                   .where.not(id: group_remit_ids_with_cashier)

      total_old_remits
=======
    total_old_remits = GroupRemit.joins(agreement: :cooperative)
                                 .where(agreement: agreement)
                                 .where('EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?', year)
                                 .where(group_remits: { status: 4})
                                 .where.not(id: group_remit_ids_with_cashier)
                                 .count
>>>>>>> main

    total_old_remits
  end


  def self.total_lppi_premium_old(agreement, year)
    lppi = total_old_process(agreement, year)
    .joins(:loan_batches)
    .sum("CASE WHEN adjusted_prem > 0 THEN adjusted_prem ELSE premium END")
  end

  def self.total_gyrt_premium_old(agreement, year)
    total_old_process(agreement, year)
    .joins(:batches)
    .sum(:premium)
  end


  def self.total_premium_old(agreement, year)
    lppi = total_lppi_premium_old(agreement, year)


    gyrt = total_gyrt_premium_old(agreement, year)

    total = lppi + gyrt
  
    total

  end

  def self.total_lppi_premium_new(agreement, year) 
    lppi = total_life_collection_receipts(agreement, year)
  
    result = lppi.where(entriable_type: "LoanInsurance::GroupRemit")
  
    result.sum(:amount)
  end

  def self.total_gyrt_premium_new(agreement, year)
    gyrt = total_life_collection_receipts(agreement, year)

    result = gyrt.where(entriable_type: "Remittance")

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
    .where(agreement: agreement)
    .where('payment_receipts.status = ?', '1')
    .where('YEAR(payment_receipts.receipt_date) = ?', year)
    .order('payment_receipts.receipt_date')
  end

  def self.total_life_collection_receipts_pending(agreement, year)
    Treasury::CashierEntry
      .left_joins(:invoice_receipts, :payment_receipts)
      .where(entriable_type: ['LoanInsurance::GroupRemit', 'Remittance'])
      .where(agreement: agreement)
<<<<<<< HEAD
      .where("YEAR(treasury_cashier_entries.or_date) = ?", year)
      .where("COALESCE(payment_receipts.status, 0) = 0")
=======
      .where('YEAR(treasury_cashier_entries.or_date) = ?', year) # ✅ Filter by `or_date`
      .where('COALESCE(payment_receipts.status, 0) = 0')
>>>>>>> main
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




end
