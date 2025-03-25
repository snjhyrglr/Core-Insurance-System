class Agents::CollectionReceiptsController < ApplicationController
  def index
    @agent = current_user.userable
    region = session[:region]
    year = session[:selected_year]
    @agreements = @agent.agreements.joins(:cooperative, :targets)
                        .where(agent: @agent)
                        .where(cooperatives: { geo_region_id: region })
                        .distinct

    @collection_receipts = Treasury::CashierEntry.total_life_collection_receipts(@agreements, year)
  end

  def for_receipts 
    @agent = current_user.userable
    region = session[:region]
    @agreements = @agent.agreements.joins(:cooperative, :targets)
                        .where(agent: @agent)
                        .where(cooperatives: { geo_region_id: region })
                        .distinct

    @collection_receipts = Treasury::CashierEntry.total_life_collection_receipts_pending(@agreements)
  end

end
