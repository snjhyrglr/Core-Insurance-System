class Agents::RemitsForOrsController < ApplicationController
  def index
    @agreements = current_user.userable.agreements
    @requests = LifeInvoiceRequest.latest_per_group_remit
  end
end
