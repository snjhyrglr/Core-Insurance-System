class PaymentReceipt < ApplicationRecord
  attr_accessor :invoice_id

  validates_numericality_of :amount, greater_than_or_equal_to: 0
  validates_presence_of :receipt_no, :receipt_date, :amount, :particulars, :deposit_date, :payor

  before_validation :cash_or_check_is_present?, :unique_or_no
  before_destroy :reindex_associated_invoices


  belongs_to :payment, optional: true
  belongs_to :accountable, polymorphic: true
  belongs_to :branch
  belongs_to :creator, class_name: 'User'
  belongs_to :editor, class_name: 'User', optional: true

  # has_many :invoices, class_name: "Treasury::9CashierEntries", foreign_key: "invoice_id"
  has_many :invoice_receipts, dependent: :destroy, class_name: 'Treasury::InvoiceReceipt'
  has_many :invoices, through: :invoice_receipts
  has_many :general_ledgers, as: :ledgerable, dependent: :destroy
  has_many :remarks, as: :remarkable, dependent: :destroy
  has_one :payment, as: :payable, dependent: :destroy

  enum status: { pending: 0, posted: 1, cancelled: 2, for_cancellation: 3 }
  enum product_category: { life: 0, nonlife: 1 }

  scope :by_status, -> (status = nil) { where(status: status) if status.present? }
  scope :by_branch, -> (branch = nil) { where(branch: branch) if branch.present? }

  def self.last_or_series(branch)
    receipts = by_branch(branch)

    if receipts.present?
      receipts.last.receipt_no.to_i + 1
    else
      1
    end
  end

  def to_s
    sprintf('%06d', self.receipt_no.to_s) # "00001"
  end

  def unique_or_no
    if self.new_record?
      if PaymentReceipt.where(vatable: self.vatable, receipt_no: self.receipt_no, branch: self.branch).present?
        errors.add(:receipt_no, 'has already been taken')
      end
    end
  end

  def entry_type
    'pr'
  end

  private

  def reindex_associated_invoices
    invoices.each(&:index!)
  end

  def cash_or_check_is_present?
    if self.cash.blank? && self.check.blank?
      errors.add(:cash, '')
      errors.add(:check, '')
    end
  end

  def self.ransackable_attributes(auth_object = nil)
    ['receipt_no']
  end
end
