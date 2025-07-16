class LifeInvoiceRequest < ApplicationRecord
  belongs_to :invoicable, polymorphic: true, optional: true

  has_many :invoice_trackers, as: :trackable, dependent: :destroy, class_name: "InvoiceRequestTracker"
  has_many :invoices, through: :invoice_trackers, source: :invoice

  scope :for_invoice_remittances, -> (employee) {
    where(invoicable: ProcessCoverage.joins(:processor).where(employees: { branch_id: employee.branch_id }))
    .requested.or(invoice_cancelled)
    .order(created_at: :desc)
  }

  scope :latest_for_invoice, -> {
    includes(:invoicable).for_invoice.order(created_at: :desc)
  }

  enum status: {
    requested: 0,
    invoice_issued: 1,
    invoice_posted: 2,
    invoice_cancelled: 3,
    voided: 4
  }

  def self.latest_per_group_remit
    latest = LifeInvoiceRequest
               .select("MAX(id) AS id")
               .where(status: [:requested, :invoice_cancelled])
               .where.not(invoicable_id: nil)
               .group(:invoicable_id)

    LifeInvoiceRequest.where(id: latest)
  end

  def self.agent_invoices_count(agreement, year)
    requests = self.latest_per_group_remit
    remittance_ids = requests.map { |request| request.invoicable&.group_remit&.id }.compact

    Agreement.where(id: agreement.ids, deleted: 0)
             .joins(:group_remits)
             .where(group_remits: { id: remittance_ids })
             .where("YEAR(group_remits.created_at) = ?", year)
             .count
  end
end
