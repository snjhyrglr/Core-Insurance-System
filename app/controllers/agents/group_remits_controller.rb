class Agents::GroupRemitsController < ApplicationController
  def index

    session[:region] = params[:region] if params[:region].present?

    respond_to do |format|
      format.html
      format.json { render json: GroupRemitDatatable.new(params, view_context: view_context, current_user: current_user, session: session) }
    end
  end
end
