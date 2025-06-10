class Agents::OldProcessReceiptsController < ApplicationController
  def index
    @agent = current_user.userable
    session[:region] = params[:region] if params[:region].present?
    session[:selected_year] ||= Time.now.year

    respond_to do |format|
      format.html
      format.json { render json: OldProcessReceiptsDatatable.new(params, view_context: view_context, current_user: current_user, session: session) }
      format.csv do
        datatable = OldProcessReceiptsDatatable.new(params, current_user: current_user, session: session)
        send_data datatable.to_csv, filename: "old_process_receipts.csv"
      end
    end
  end
end
