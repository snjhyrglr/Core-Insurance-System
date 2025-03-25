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
    session[:region] = params[:region] if params[:region].present?
    session[:selected_year] ||= Time.now.year
    
    respond_to do |format|
      format.html
      format.json { render json: ForReceiptsDatatable.new(params, view_context: view_context, current_user: current_user, session: session) }
    end
  end

end
