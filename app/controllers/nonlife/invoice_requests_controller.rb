class Nonlife::InvoiceRequestsController < ApplicationController
  def index
    @requests = Nonlife::InvoiceRequest.for_invoice.order(created_at: :desc)

    @pagy, @requests = pagy(@requests, items: 10)
  end
end
