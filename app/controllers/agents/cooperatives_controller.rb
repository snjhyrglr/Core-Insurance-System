class Agents::CooperativesController < ApplicationController
    before_action :set_agent
    before_action :authenticate_agent

    def index  
        @agent = current_user.userable
        @target_region = Target.where(agent: @agent).pluck(:geo_region_id).uniq
        session[:selected_year] = params[:selected_year] if params[:selected_year].present?
      
        cooperative_ids = @agent.agreements.pluck(:cooperative_id).uniq
        scoped_coops = Cooperative.where(id: cooperative_ids, geo_region_id: @target_region)
      
        @q = scoped_coops.ransack(params[:q])
        @pagy, @cooperatives = pagy(@q.result(distinct: true), items: 10)
      end
      
      

    
    def coop_members
        @cooperative = Cooperative.find(params[:id])
        @members = @cooperative.coop_members
    end
    
      
    def show
        @cooperative = Cooperative.find(params[:id])
        @agreements = @agent.agreements.where(cooperative: @cooperative)
        @members = @cooperative.coop_members
    end

    private 

    def set_agent 
        @agent = Agent.find(params[:agent_id])
    end
    
    
    def authenticate_agent 
        if @agent != current_user.userable 
            redirect_to authenticated_root_path, alert: "You are unauthorized to access this page"  
        end

    end
    
      

  end
