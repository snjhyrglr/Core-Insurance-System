class PaymentReceipt < ApplicationRecord
  attr_accessor :invoice_id

  validates_numericality_of :amount, greater_than_or_equal_to: 0
  validates_presence_of :receipt_no, :receipt_date, :amount, :particulars, :deposit_date

  before_validation :cash_or_check_is_present?

  belongs_to :payment, optional: true
  belongs_to :accountable, polymorphic: true

  # has_many :invoices, class_name: "Treasury::CashierEntries", foreign_key: "invoice_id"
  has_many :invoice_receipts, dependent: :destroy, class_name: "Treasury::InvoiceReceipt"
  has_many :invoices, through: :invoice_receipts
  has_one :payment, as: :payable, dependent: :destroy

  enum status: { pending: 1, posted: 2, cancelled: 3 }

  private

  def cash_or_check_is_present?
    if self.cash.blank? && self.check.blank?
      errors.add(:cash, "")
      errors.add(:check, "")
    end
  end

  def self.ransackable_attributes(auth_object = nil)
    ["receipt_no"]
  end
end
