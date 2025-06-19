class Nonlife::InvoiceRequestsController < ApplicationController
  def index
    @requests = Nonlife::InvoiceRequest.for_invoice
                                       .by_branch(current_user.userable.branch)

    @pagy, @requests = pagy(@requests, items: 10)
  end
end
