class Agents::CooperativesController < ApplicationController
   
    def index
        @agent = Agent.find(params[:agent_id])
    end
   
    def show
        @agent = Agent.find(params[:agent_id])
        @cooperative = Cooperative.find(params[:id])
        @agreements = @agent.agreements.where(cooperative: @cooperative)
      end
  end
  