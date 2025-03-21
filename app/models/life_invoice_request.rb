class LifeInvoiceRequest < ApplicationRecord
  belongs_to :invoicable, polymorphic: true, optional: true

  has_many :invoice_trackers, as: :trackable, dependent: :destroy, class_name: "InvoiceRequestTracker"

  scope :for_invoice, -> { requested.or(invoice_cancelled) }

  scope :latest_for_invoice, -> {
    includes(:invoicable).for_invoice.order(created_at: :desc)
  }

  enum status: {
    requested: 0,
    invoice_issued: 1,
    invoice_posted: 2,
    invoice_cancelled: 3
  }

  def self.latest_per_group_remit
    latest_for_invoice
                    .reject { |req| req.invoicable.nil? }  # Skip records where invoicable is nil
                    .group_by { |req| req.invoicable.group_remit.id }
                    .transform_values { |reqs| reqs.max_by(&:created_at) }
                    .values

  end


  def self.agent_invoices_count(agreement)
    requests = self.latest_per_group_remit
  
    requests.sum do |request|
      remittance = request.invoicable.group_remit
  
      Agreement.where(id: agreement.ids)
               .joins(:group_remits)
               .where(group_remits: { id: remittance.id })
               .count
    end
  end
  

end
