class Agents::CollectionReceiptsController < ApplicationController
  def index
    @agent = current_user.userable
    session[:region] = params[:region] if params[:region].present?
    session[:selected_year] ||= Time.now.year

    respond_to do |format|
      format.html
      format.json { render json: CollectionReceiptsDatatable.new(params, view_context: view_context, current_user: current_user, session: session) }
    end
  end

  def for_receipts
    @agent = current_user.userable
    session[:region] = params[:region] if params[:region].present?
    session[:selected_year] ||= Time.now.year
    
    respond_to do |format|
      format.html
      format.json { render json: ForReceiptsDatatable.new(params, view_context: view_context, current_user: current_user, session: session) }
    end
  end  # This should be the only `end` for `for_receipts` method.

end  # This `end` closes the class definition (MISSING IN YOUR CODE)
