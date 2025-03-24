class Api::Life::AgentTargetsController < ApplicationController
    def show
      agent = current_user.userable
      region = session[:region]
  
      target_premium = Target.where(agent: agent, geo_region_id: region).sum(:amount)
  
      render json: { target_premium: target_premium }
    end
  end
