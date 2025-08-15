class PaymentReceipt < ApplicationRecord
  include MeiliSearch::Rails
  extend Pagy::Meilisearch

  attr_accessor :invoice_id

  validates_numericality_of :amount, greater_than_or_equal_to: 0
  validates_presence_of :receipt_no, :receipt_date, :amount, :particulars, :deposit_date, :payor

  before_validation :cash_or_check_is_present?, :unique_or_no
  before_destroy :reindex_associated_invoices


  belongs_to :payment, optional: true
  belongs_to :accountable, polymorphic: true
  belongs_to :branch
  belongs_to :creator, class_name: 'User', optional: true
  belongs_to :editor, class_name: 'User', optional: true

  # has_many :invoices, class_name: "Treasury::9CashierEntries", foreign_key: "invoice_id"
  has_many :invoice_receipts, dependent: :destroy, class_name: 'Treasury::InvoiceReceipt'
  has_many :invoices, through: :invoice_receipts
  has_many :general_ledgers, as: :ledgerable, dependent: :destroy
  has_many :remarks, as: :remarkable, dependent: :destroy
  has_one :payment, as: :payable, dependent: :destroy

  enum status: { pending: 0, posted: 1, cancelled: 2, for_cancellation: 3 }
  enum product_category: { life: 0, nonlife: 1 }

  # * Meilisearch * #
  meilisearch do
    attribute :id, :created_at, :receipt_no, :receipt_date, :amount, :particulars, :deposit_date, :payor, :branch_id, :status, :product_category, :vatable

    attribute :status_value do
      status_before_type_cast # returns integer
    end

    attribute :product_category_value do
      product_category_before_type_cast # returns integer
    end

    attribute :receipt_no_numeric do
      receipt_no.to_i.to_s if receipt_no.present?
    end

    attribute :branch_code do
      branch&.branch_code
    end

    attribute :creator_name do
      creator&.get_fullname
    end

    searchable_attributes [:receipt_no, :receipt_no_numeric, :payor, :particulars]
    sortable_attributes [:receipt_no, :receipt_date, :deposit_date, :created_at]
    filterable_attributes [:receipt_date, :deposit_date, :product_category_value, :status_value, :branch_id, :vatable]
    ranking_rules ['sort', 'words', 'proximity', 'attribute', 'typo', 'exactness']
  end

  scope :by_status, -> (status = nil) { where(status: status) if status.present? }
  scope :by_branch, -> (branch = nil) { where(branch: branch) if branch.present? }
  scope :by_territory, -> (current_user) { where(branch: current_user.userable.branch.territory.branches.pluck(:id)) }
  scope :by_agent, -> (invoices) { joins(:invoices).where(invoices: { id: invoices.pluck(:id)}) }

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

  def self.to_csv
    column_names = ["ID", "RECEIPT NO.", "RECEIPT DATE", "AMOUNT", "PARTICULARS", "COOP", "SALES PERSON", "STATUS", "TOTAL AGENT COMMISSION", "TOTAL SERVICE FEE", "BRANCH", "PRODUCT CATEGORY", "POLICY NO."]
    CSV.generate(headers: true) do |csv|
      csv << column_names
      all.each do |pr|
        csv << [
          pr.id,
          pr.receipt_no,
          pr.receipt_date,
          pr.amount,
          pr.particulars,
          pr.payor,
          pr.invoices.first.present? ? pr.invoices.first.agent : '-',
          pr.status.titleize,
          pr.invoices.present? && pr.invoices.sum(:agent_com) > 0 ? pr.invoices.sum(:agent_com) : '-',
          pr.invoices.present? && pr.invoices.sum(:service_fee) > 0 ? pr.invoices.sum(:service_fee) : '-',
          pr.branch.name,
          pr.product_category.titleize,
          pr.invoices.first.present? ? pr.invoices.first.policy_number : '-'
        ]
      end
    end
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
