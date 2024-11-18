class Treasury::CashierEntry < ApplicationRecord
  attr_accessor :dummy_payee, :dummy_entry_type, :product_check, :vat_check, :discount_check, :view_agent, :view_plan
  before_save :add_deposit, :check_fields, :format_or_no
  # before_validation :unique_or_no, :cash_or_check_is_present?

  validates_presence_of :or_no, :or_date, :treasury_account_id, :amount, :branch_id, :particulars#, :global_entriable, :employee_id,

  enum status: { pending: 0, posted: 1, cancelled: 2, for_approval: 3}

  belongs_to :treasury_account, class_name: "Treasury::Account"
  # belongs_to :treasury_payment_type, class_name: "Treasury::PaymentType", optional: true
  belongs_to :branch
  belongs_to :employee, optional: true
  belongs_to :agent, optional: true

  belongs_to :entriable, polymorphic: true, optional: true
  belongs_to :agreement, optional: true
  belongs_to :plan, optional: true
  belongs_to :group_remit, optional: true

  has_many :bills, class_name: "Treasury::BillingStatement", dependent: :destroy
  has_many :general_ledgers, as: :ledgerable, dependent: :destroy
  has_many :transmittable_ors, as: :transmittable, inverse_of: :transmittable
  has_many :transmittals, through: :transmittable_ors

  scope :for_production, ->{ includes(:agent, :plan).where.not(plan: nil).or(Treasury::CashierEntry.where(insurance: true)) }
  scope :for_branch_filtered, ->(branch, date_from, date_to) { includes(:agent, :plan).where(or_date: date_from..date_to, branch: branch).where("plan_id IS NOT NULL OR insurance = ?", true) }


  ORS = Treasury::CashierEntry.all.to_a

  scope :for_mis_encoding, -> {
    posted.includes(:agreement)
    .where.not(or_no: GroupRemit.pluck(:official_receipt))
    .where.not(plan_id: nil)
   }

  def to_s
    self.or_no
  end

  def set_net_amount
    self.net_amount = self.amount - self.discount - self.withholding_tax - self.unuse - self.service_fee
  end

  def for_transmittal
    "#{self.or_no} - #{entriable}"
  end

  def self.receipt_book_pdf(employee_id, date_from, date_to, type)
    Reports::BooksPdfJob.perform_async(employee_id, date_from, date_to, type)
  end

  def self.get_cashier_entry(or_no, cooperative)
    find_by(or_no: or_no, entriable: cooperative)
  end

  def reference
    self.or_no
  end

  def entry_type
    'ce'
  end

  def self.payment_enum_value(key)
    key = key.to_sym
    payment_types[key] if payment_types.key?(key)
  end

  def global_entriable
    self.entriable.to_global_id if self.entriable.present?
  end

  def global_entriable=(entriable)
    self.entriable = GlobalID::Locator.locate entriable
  end

  def coop
    if remittance?
      entriable.payable.agreement.cooperative
    else
      entriable
    end
  end

  def show_agent
    if self.agreement.present?
      self.agreement.agent or entriable.payable.agreement.agent
    end
  end

  def total_amount
    if remittance?
      entriable.payable.gross_premium
    else
      amount
    end
  end

  def remittance?
    self.entriable_type == 'Payment'
  end

  def check_if_mis_encoded
    agreement&.group_remits&.find_by(group_remits: { official_receipt: self.or_no})
  end

  def self.check_ors_agreement(agreement)
    where(entriable: agreement.cooperative, plan: agreement.plan, agreement: nil).count
  end

  def self.get_ors(agreement)
    where(entriable: agreement.cooperative, plan: agreement.plan, agreement: nil)
  end

  def check_agreement
    coop = if entriable.class.name == 'Payment'
              entriable.payable.cooperative
            else
              entriable
            end

    if plan.present?
      self.agreement = Agreement.find_by(cooperative: coop, plan: plan)
    else
      self.agreement = nil
    end

    save!
  end

  def add_deposit
    self.deposit = self.amount if self.deposit.nil?
  end

  private

  def cash_or_check_is_present?
    if self.cash.blank? && self.check.blank?
      errors.add(:cash, "")
      errors.add(:check, "")
    end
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


  def self.ransackable_attributes(auth_object = nil)
    ["or_no"]
  end

  def check_fields
    unless self.vatable?
      self.vat_exempt = 0
      self.zero_rated = 0
      self.vatable_amount = 0
      self.vat = 0
    end
  end

  # def set_agent_commission
  #   if self.agent.present?
  #     if self.entriable_type == "Cooperative"

  #     end
  #   end
  # end

end
