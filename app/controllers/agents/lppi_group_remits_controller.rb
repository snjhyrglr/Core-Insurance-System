class Agents::LppiGroupRemitsController < ApplicationController
  def index
    respond_to do |format|
      format.html # This should load the index.html.erb
      format.json { render json: LppiDatatable.new(params, view_context: view_context, current_user: current_user) }
    end
  end
end
