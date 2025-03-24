class Agents::RemitsForOrsController < ApplicationController
  def index
    @agent = current_user.userable
    region = session[:region]
    @agreements = @agent.agreements.joins(:cooperative, :targets)
                                     .where(agent: @agent)
                                     .where(cooperatives: { geo_region_id: region })
                                     .distinct
  
    @requests = LifeInvoiceRequest.latest_per_group_remit
  end
end
