class Agents::OldProcessReceiptsController < ApplicationController
  def index
    @agent = current_user.userable
    session[:region] = params[:region] if params[:region].present?
    session[:selected_year] ||= Time.now.year

    respond_to do |format|
      format.html
      format.json { render json: OldProcessReceiptsDatatable.new(params, view_context: view_context, current_user: current_user, session: session) }
    end
  end
end
