class LifeInvoiceRequest < ApplicationRecord
  belongs_to :invoicable, polymorphic: true, optional: true

  has_many :invoice_trackers, as: :trackable, dependent: :destroy, class_name: "InvoiceRequestTracker"

  scope :for_invoice, -> { requested.or(invoice_cancelled).or(invoice_issued) }

  enum status: {
    requested: 0,
    invoice_issued: 1,
    invoice_posted: 2,
    invoice_cancelled: 3
  }
end
