class Api::Life::AgentTargetsController < ApplicationController
  before_action :authenticate_user!  # Ensure user is logged in
  before_action :authorize_agent!

    def show
      agent = current_user.userable
      region = session[:region]
      selected_fiscal_year = FiscalYear.find_by(name: session[:selected_year].to_i)
     
      target_premium = Target.where(agent: agent, geo_region_id: region, fiscal_year: selected_fiscal_year ).sum(:amount)
  
      render json: { target_premium: target_premium }
    end


    private

    def authorize_agent!
      unless current_user.userable_type == "Agent" || current_user.admin?
        render json: { error: "Unauthorized" }, status: :unauthorized
      end
    end
  
  end
