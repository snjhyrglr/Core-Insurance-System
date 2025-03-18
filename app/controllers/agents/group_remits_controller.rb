class Agents::GroupRemitsController < ApplicationController
  def index

    respond_to do |format|
      format.html
      format.json { render json: GroupRemitDatatable.new(params, view_context: view_context, current_user: current_user) }
    end
  end
end
