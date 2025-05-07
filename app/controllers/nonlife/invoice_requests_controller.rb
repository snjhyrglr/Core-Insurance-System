class Nonlife::InvoiceRequestsController < ApplicationController
  def index
    @requests = Nonlife::InvoiceRequest.for_invoice

    @pagy, @requests = pagy(@requests, items: 10)
  end
end
