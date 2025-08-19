class Accounting::Check < Accounting::Voucher
  include Filterable

  validates_presence_of :treasury_account_id, :amount
  before_save :format_cv_no, if: :new_record?

  has_many :business_checks, class_name: "Treasury::BusinessCheck", foreign_key: :voucher_id, dependent: :destroy

  scope :for_business_check, -> {
    where(status: :posted, claimable: false, audit: :approved)
  }

  scope :disbursements, -> {
    #* EXCLUSION LOGIC:
    #* - No debit cash
    cash_in_bank_ids = Treasury::Account.where("LOWER(name) LIKE ?", "%cash in bank%").select(:id)

    joins(:general_ledgers)
      .where(general_ledgers: { ledger_type: :debit })
      .where.not(general_ledgers: { accountable_type: [nil, ""] })
      .where.not(general_ledgers: { accountable_id: cash_in_bank_ids})
  }

  def self.disbursement_book_pdf(employee_id, date_from, date_to, type)
    Reports::BooksPdfJob.perform_async(employee_id, date_from, date_to, type)
  end

  def reference
    "#{self.voucher}"
  end

  def payment_type
    'Check Voucher'
  end

  def entry_type
    'cv'
  end

  def total_amount
    amount
  end

  private

  def format_cv_no
    self.voucher = "CV#{self.voucher}"
  end

  def self.ransackable_attributes(auth_object = nil)
    ["voucher"]
  end
end
