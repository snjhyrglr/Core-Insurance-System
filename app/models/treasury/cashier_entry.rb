class Treasury::CashierEntry < ApplicationRecord
  attr_accessor :dummy_payee, :dummy_entry_type, :product_check, :vat_check, :discount_check, :view_agent, :view_plan,
                :request_id, :nl_id, :req_id

  before_save :format_or_no, :set_agreement
  before_validation :unique_or_no, :set_net_amount, :check_computation#, :set_fields


  validates :coop_branch, presence: true, if: -> { plan.present? }
  validates_presence_of :or_no, :or_date, :amount, :branch_id,
                        :particulars, :global_entriable, :employee_id, :product_category, :deposit, :amount, :discount,
                        :withholding_tax, :unuse, :service_fee, :vat, :vatable_amount, :vat_exempt, :zero_rated
  validates_numericality_of :deposit, :amount, :discount, :withholding_tax, :unuse,
                            :service_fee, :vat, :vatable_amount, :vat_exempt, :zero_rated, greater_than_or_equal_to: 0

  enum status: { pending: 0, posted: 1, cancelled: 2, for_approval: 3, for_cancellation: 4 }
  enum product_category: { life: 0, nonlife: 1}

  belongs_to :treasury_account, class_name: "Treasury::Account", optional: true
  belongs_to :branch
  belongs_to :employee, optional: true
  belongs_to :editor, class_name: "User", optional: true
  belongs_to :agent, optional: true
  belongs_to :entriable, polymorphic: true, optional: true
  belongs_to :agreement, optional: true
  belongs_to :plan, optional: true
  belongs_to :group_remit, optional: true
  belongs_to :coop_branch, optional: true

  has_many :bills, class_name: "Treasury::BillingStatement", dependent: :destroy
  has_many :general_ledgers, as: :ledgerable, dependent: :destroy
  has_many :transmittable_ors, as: :transmittable, inverse_of: :transmittable
  has_many :transmittals, through: :transmittable_ors
  has_many :batches, foreign_key: "invoice_id"
  has_many :loan_batches, class_name: "LoanInsurance::Batch", foreign_key: "invoice_id"
  belongs_to :payment_receipt, optional: true
  has_many :payments, foreign_key: "invoice_id"
  has_many :invoice_receipts, dependent: :destroy, class_name: "Treasury::InvoiceReceipt", foreign_key: "invoice_id"
  has_many :payment_receipts, through: :invoice_receipts
  has_many :remarks, as: :remarkable, dependent: :destroy

  has_one :invoice_request_tracker, class_name: "InvoiceRequestTracker", foreign_key: "invoice_id", dependent: :destroy


  ORS = Treasury::CashierEntry.all.to_a

  scope :by_status, ->(status) { where(status: status) if status.present? }
  scope :by_employee, ->(employee) {
    employee = Employee.find(employee)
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
    .where("plan_id IS NOT NULL OR insurance = ?", true)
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

    if plan_id == "gyrt"
      joins(agreement: :plan).where(plans: { plan_type: :gyrt })
    else
      joins(agreement: :plan).where(plans: { id: plan_id })
    end
  }


  scope :by_agent, -> (agent_id) {
    return if agent_id.nil? || agent_id.empty?

    where(agent: Agent.find(agent_id))
  }

  #* Class Methods *#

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

  #* Insance Methods *#

  def to_s
    self.or_no
  end

  def plan_acronym
    self.agreement.plan.try(:acronym) || '-'
  end

  def comm_type
    agreement&.comm_type&.gsub(" Commission", '')&.upcase || '-'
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
    entriable_type == "Nonlife::InvoiceRequest"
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
    # agent_com_percentage = if self.overage_premium?
    #                         self.agreement.loan_rates.find_by(min_age: 66)&.agent_sf.to_s.to_f
    #                       else
    #                         self.agreement.loan_rates.find_by(max_age: 65)&.agent_sf.to_s.to_f
    #                       end

    self.agent_com = self.entriable.agent_commission_without_ors

    # self.commission_rate = agent_com_percentage
  end

  def amount_to_words
    # Convert the integer part to words
    integer_part_words = deposit.to_i.to_words
    # Convert the decimal part to words
    decimal_part = (deposit.modulo(1) * 100).to_i
    # Format the result
    "#{integer_part_words.titleize} Pesos and #{decimal_part}/100 only"
  end

  #* Conditional Methods *#

  def is_for_lppi?
    agreement&.plan&.acronym == "LPPI"
  end

  def is_for_gyrt?
    ["GYRT", "GYRTFR", "GYRTBR"].include?(agreement&.plan&.acronym)
  end

  def remittance?
    self.entriable_type == 'Remittance' || self.entriable_type == 'LoanInsurance::GroupRemit' || self.plan.present?
  end

  private

  def self.ransackable_attributes(auth_object = nil)
    ["or_no"]
  end

  def self.ransackable_associations(auth_object = nil)
    ["agent", "agreement", "payment_receipt", "plan", "remarks"]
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
    self.or_no = sprintf("%06d", self.or_no.to_i) # "00001"
  end

  def unique_or_no
    if self.new_record?
      if Treasury::CashierEntry.where(status: :posted, vatable: self.vatable, or_no: self.or_no, branch: self.branch).present?
        errors.add(:or_no, "has already been taken")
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
        .where(entriable_type: "Remittance")
        .where("YEAR(or_date) = ?", Date.today.year)
        .group("treasury_cashier_entries.id")
        .select("treasury_cashier_entries.*, SUM(payment_receipts.amount) AS total_payments")
  end

<<<<<<< HEAD
  def self.compute_gyrt_premium(agreement, year)
    self.where(agreement: agreement)
        .where(entriable_type: "Remittance")
        .where("YEAR(or_date) = ?", year)
        .joins(:payment_receipts)
        .sum("amount")
  end


  def self.compute_gyrt_agent_sf(agreement, year)
    self.where(agreement: agreement)
        .where(entriable_type: "Remittance")
        .where("YEAR(or_date) = ?", year)
        .joins(:payment_receipts)
        .sum(:agent_com)
=======
  def self.compute_gyrt_premium(agreement, year)  
    # self.where(agreement: agreement)
    #     .where(entriable_type: "Remittance")
    #     .where("YEAR(or_date) = ?", year) 
    #     .joins(:payment_receipts) 
    #     .sum("amount") 

     entries = self
      .where(agreement: agreement)
      .where(entriable_type: "Remittance")
      .where("YEAR(treasury_cashier_entries.or_date) = ?", year)
      .left_joins(:payment_receipts)
  
    receipts_total = entries.sum("payment_receipts.amount")    

    premium_from_old_combined = GroupRemit
    .joins(agreement: :cooperative)
    .left_joins(:batches)
    .where(agreement: agreement)
    .where("EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?", year)
    .where(group_remits: { status: 4 })
    .sum("batches.premium") || 0

    receipts_total.to_d + premium_from_old_combined.to_d

  

  end

  
  def self.compute_gyrt_agent_sf(agreement, year)  

    old_process_sf = GroupRemit
                            .joins(agreement: :cooperative)
                            .left_joins(:batches)
                            .where(agreement: agreement)
                            .where("EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?", year)
                            .where(group_remits: { status: 4 })
                            .sum("batches.agent_sf_amount") || 0

    new_process_sf = self.where(agreement: agreement)
                          .where(entriable_type: "Remittance")
                          .where("YEAR(or_date) = ?", year) 
                          .joins(:payment_receipts) 
                          .sum(:agent_com) 

    new_process_sf + old_process_sf
  
>>>>>>> 4d9cd218 (Reflect old process commissions)
  end


  def self.lppi_payments(agreement)
    self.joins(:payment_receipts)
        .where(agreement: agreement)
        .where(entriable_type: "LoanInsurance::GroupRemit")
        .where("YEAR(or_date) = ?", Date.today.year)
        .group("treasury_cashier_entries.id")
        .select("treasury_cashier_entries.*, SUM(payment_receipts.amount) AS total_payments")
  end
<<<<<<< HEAD


  def self.compute_lppi_premium(agreement, year)
    self.where(agreement: agreement)
        .where(entriable_type: "LoanInsurance::GroupRemit")
        .where("YEAR(or_date) = ?", year)
        .joins(:payment_receipts)
        .sum("amount")
  end

  def self.compute_lppi_agent_sf(agreement, year)
    self.where(agreement: agreement)
    .where(entriable_type: "LoanInsurance::GroupRemit")
    .where("YEAR(or_date) = ?", year)
    .joins(:payment_receipts)
    .sum("agent_com")
=======
  
  
  # def self.compute_lppi_premium(agreement, year)
  #   self.where(agreement: agreement)
  #       .where(entriable_type: "LoanInsurance::GroupRemit")
  #       .where("YEAR(or_date) = ?", year) 
  #       .joins(:payment_receipts)
  #       .sum("amount") 
  # end

  def self.compute_lppi_premium(agreement, year)
    # New process: Get entries with receipts
    entries = self
      .where(agreement: agreement)
      .where(entriable_type: "LoanInsurance::GroupRemit")
      .where("YEAR(treasury_cashier_entries.or_date) = ?", year)
      .left_joins(:payment_receipts)
  
    receipts_total = entries.sum("payment_receipts.amount")
  
    # Old process: Get premiums directly from batches not linked to cashier
    group_remit_ids_with_cashier = entries.pluck(:entriable_id)
  
    # premiums_from_old = LoanInsurance::Batch
    #   .joins(:group_remit)
    #   .where(group_remits: { agreement_id: agreement.ids })
    #   .where("YEAR(group_remits.effectivity_date) = ?", year)
    #   .sum(:premium)
  

    # premium_from_old_with_or = GroupRemit
    #   .joins(agreement: :cooperative)
    #   .left_joins(:loan_batches)
    #   .where(agreement: agreement)
    #   .where("EXTRACT(YEAR FROM group_remits.or_date) = ?", 2025)
    #   .where(group_remits: { status: 4 })
    #   .sum("loan_insurance_batches.premium") || 0

    # premium_from_old_without_or_date = GroupRemit
    #                                             .joins(agreement: :cooperative)
    #                                             .left_joins(:loan_batches)
    #                                             .where(agreement: agreement)
    #                                             .where("EXTRACT(YEAR FROM loan_insurance_batches.effectivity_date) = ?", 2025)
    #                                             .where(group_remits: { status: 4 })
    #                                             .sum("loan_insurance_batches.premium") || 0
                                                

    premium_from_old_combined = GroupRemit
    .joins(agreement: :cooperative)
    .left_joins(:loan_batches)
    .where(agreement: agreement)
    .where("EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?", year)
    .where(group_remits: { status: 4 })
    .sum("loan_insurance_batches.premium") || 0
  


    # premium_from_old = premium_from_old_with_or +  premium_from_old_without_or_date


    receipts_total.to_d + premium_from_old_combined.to_d
  end
  
  
  
  
  def self.compute_lppi_agent_sf(agreement, year)
    
    old_process_sf = GroupRemit
                      .joins(agreement: :cooperative)
                      .left_joins(:loan_batches)
                      .where(agreement: agreement)
                      .where("EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?", year)
                      .where(group_remits: { status: 4 })
                      .sum("loan_insurance_batches.agent_sf_amount") || 0
    
    new_process_sf = self.where(agreement: agreement)
                        .where(entriable_type: "LoanInsurance::GroupRemit")
                        .where("YEAR(or_date) = ?", year) 
                        .joins(:payment_receipts) 
                        .sum("agent_com") 

    new_process_sf + old_process_sf

>>>>>>> 4d9cd218 (Reflect old process commissions)
  end


  def self.total_life_collection_receipts(agreement, year)
      joins(:invoice_receipts, :payment_receipts)
      .where(agreement: agreement)
      .where("payment_receipts.status = ?", "1")
      .where("YEAR(payment_receipts.receipt_date) = ?", year)
      .order("payment_receipts.receipt_date")
  end



  def self.total_life_collection_receipts_pending(agreement, year)
    left_joins(:invoice_receipts, :payment_receipts)
      .where(agreement: agreement)
      .where("YEAR(treasury_cashier_entries.or_date) = ?", year) # ✅ Filter by `or_date`
      .where("COALESCE(payment_receipts.status, 0) = 0")
  end
<<<<<<< HEAD
=======

  def self.pending_agent_com(agreement, year)

    old_process_lppi_pending = GroupRemit
                      .joins(agreement: :cooperative)
                      .left_joins(:loan_batches)
                      .where(agreement: agreement)
                      .where("EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?", year)
                      .where(group_remits: { status: 1 })
                      .sum("loan_insurance_batches.agent_sf_amount") || 0

     old_process_gyrt_pending = GroupRemit
                            .joins(agreement: :cooperative)
                            .left_joins(:batches)
                            .where(agreement: agreement)
                            .where("EXTRACT(YEAR FROM COALESCE(group_remits.or_date)) = ?", year)
                            .where(group_remits: { status: 1 })
                            .sum("batches.agent_sf_amount") || 0



   new_process =  self.left_joins(:invoice_receipts, :payment_receipts)
      .where(agreement: agreement)
      .where("YEAR(treasury_cashier_entries.or_date) = ?", year) # ✅ Filter by or_date
      .where("COALESCE(payment_receipts.status, 0) = 0")
      .sum(:agent_com)

    new_process + old_process_gyrt_pending + old_process_lppi_pending
  end
>>>>>>> 4d9cd218 (Reflect old process commissions)




end
