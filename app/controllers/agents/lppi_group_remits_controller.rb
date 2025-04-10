class Agents::LppiGroupRemitsController < ApplicationController
  def index
    
    session[:region] = params[:region] if params[:region].present?
    
    respond_to do |format|
      format.html
      format.json { render json: LppiDatatable.new(params, view_context: view_context, current_user: current_user, session: session) }
    end
  end
  

  private

def filtered_params
  params.permit(:draw, :start, :length, search: [:value, :regex], order: [:column, :dir])
end
end
