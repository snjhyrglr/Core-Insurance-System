class Api::Life::AgentTargetsController < ApplicationController
    def show
      agent = current_user.userable
      region = session[:region]
      selected_fiscal_year = FiscalYear.find_by(name: session[:selected_year].to_i)
     
      target_premium = Target.where(agent: agent, geo_region_id: region, fiscal_year: selected_fiscal_year ).sum(:amount)
  
      render json: { target_premium: target_premium }
    end
  end
