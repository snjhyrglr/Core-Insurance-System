class Accounting::Voucher < ApplicationRecord
  validates_presence_of :date_voucher, :particulars, :voucher, :particulars, :status, :audit, :type, :branch, :payable_type, :payable_id, :global_payable, :employee_id

  belongs_to :payable, polymorphic: true
  belongs_to :voucher_request, class_name: "Accounting::VoucherRequest", foreign_key: :request_id, optional: true
  # belongs_to :treasury_account, class_name: "Treasury::Account", foreign_key: :treasury_account_id, optional: true
  belongs_to :accountable, polymorphic: true, optional: true
  belongs_to :employee, optional: true
  belongs_to :branch

  has_many :general_ledgers, as: :ledgerable, dependent: :destroy
  has_many :remarks, as: :remarkable, dependent: :destroy

  enum audit: { for_audit: 0, approved: 1, pending_audit: 2 }
  enum status: {
    pending: 0,
    posted: 1, # in views this is called "approved"
    cancelled: 2,
    for_approval: 3 # in views this is called "posted"
  }

  enum product_category: { life: 0, nonlife: 1}

  scope :checks, -> { where(type: "Accounting::Check") }
  scope :journals, -> { where(type: "Accounting::Journal") }
  scope :debit_advices, -> { where(type: "Accounting::DebitAdvice") }
  scope :within_date_debit_and_credit_total, -> (range) {
    start_date = range.nil? ? Date.today.beginning_of_year : range.min
    end_date = range.nil? ? Date.today : range.max

    left_joins(:general_ledgers)
      .select("accounting_vouchers.*,
               COALESCE(SUM(CASE WHEN general_ledgers.ledger_type = 0 THEN general_ledgers.amount ELSE 0 END), 0) AS total_debit,
               COALESCE(SUM(CASE WHEN general_ledgers.ledger_type = 1 THEN general_ledgers.amount ELSE 0 END), 0) AS total_credit")
      .where(date_voucher: start_date..end_date)
      .group("accounting_vouchers.id")
      .preload(:payable, general_ledgers: :accountable)
  }

  scope :disbursements, -> {
    # where("INNER JOIN general_ledgers ON general_ledgers.ledgerable_type = 'Accounting::Voucher' AND general_ledgers.ledgerable_id = accounting_vouchers.id")
    # .where("general_ledgers.accountable_type IS NOT NULL")
    # .where("general_ledgers.accountable_id IS NOT NULL")
    # .where("general_ledgers.accountable_id NOT IN (SELECT id FROM treasury_accounts WHERE name LIKE '%cash in bank%')")
    # .distinct
    # joins(:general_ledgers)
    # .where.not(general_ledgers: { accountable_type: nil})
    # .where.not( general_ledgers: {
    #   id: GeneralLedger.joins("INNER JOIN treasury_accounts ON general_ledgers.accountable_type = 'Treasury::Account' AND general_ledgers.accountable_id = treasury_accounts.id")
    #     .where(ledger_type: :debit)
    #     .where("LOWER(treasury_accounts.name) LIKE ?", "%cash in bank%")
    #     .select(:ledgerable_id)
    # })
    # .distinct

    # Exclude vouchers that have debit entries with "cash in bank" accounts
    # This follows the rules from DisbursementJournalExceptions service
    # where.not(
    #   id: GeneralLedger.joins("INNER JOIN treasury_accounts ON general_ledgers.accountable_type = 'Treasury::Account' AND general_ledgers.accountable_id = treasury_accounts.id")
    #     .where(ledger_type: :debit)
    #     .where("LOWER(treasury_accounts.name) LIKE ?", "%cash in bank%")
    #     .where.not(accountable_type: nil)
    #     .select(:ledgerable_id)
    # )
  }

  # def self.with_total_debit_and_credit(range)
  #   start_date = range.nil? ? Date.today.beginning_of_year : range.min
  #   end_date = range.nil? ? Date.today : range.max
  #   binding.pry
  #   preload(:payable)
  #   .joins(:general_ledgers)
  #   .select("accounting_vouchers.*,
  #           COALESCE(SUM(CASE WHEN (general_ledgers.ledger_type = 0 AND (general_ledgers.transaction_date BETWEEN '#{start_date}' AND '#{end_date}'))
  #                             THEN general_ledgers.amount ELSE 0 END), 0) AS total_debit,
  #           COALESCE(SUM(CASE WHEN (general_ledgers.ledger_type = 1 AND (general_ledgers.transaction_date BETWEEN '#{start_date}' AND '#{end_date}'))
  #                             THEN general_ledgers.amount ELSE 0 END), 0) AS total_credit")
  #   .group("accounting_vouchers.id")
  # end

  def to_s
    self.voucher
  end

  def bank_account
    self.treasury_account_type&.constantize&.find(self.treasury_account_id)
  end


  def for_nonlife?
    payable_type == "Nonlife::InvoiceRequest"
  end

  def self.pending_for_audit
    where.not(type: 'Accounting::Journal')
    .where.not(post_date: nil)
    .where(status: [:posted, :pending])
    .order(created_at: :desc)
  end

  def notify_creator(message)
    Notification.create!(notifiable: self.employee, message: message)
  end

  def global_payable
    self.payable.to_global_id if self.payable.present?
  end

  def global_payable=(payable)
    self.payable = GlobalID::Locator.locate payable
  end

  def self.ransackable_associations(auth_object = nil)
    ["payable"]
  end
end
