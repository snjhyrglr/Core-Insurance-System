class Nonlife::InvoiceRequestsController < ApplicationController
  def index
    @requests = Nonlife::InvoiceRequest.for_invoice_remittances

    @pagy, @requests = pagy(@requests, items: 10)
  end
end
