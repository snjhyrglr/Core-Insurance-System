class Agents::Cooperatives::AgreementsController < ApplicationController
    before_action :set_agreement, only: [:show]
    before_action :authorize_agent!, only: [:show]
  
    def show
      @remittances = @agreement.group_remits
    end
    
    def coop_members
        @cooperative = Cooperative.find(params[:cooperative_id])
        @members = @cooperative.coop_members
    end
    private
  
    def set_agreement
      @agreement = Agreement.find(params[:id])
    end
  
    def authorize_agent!
      agent = current_user.userable
  
      unless agent.is_a?(Agent) && @agreement.agent_id == agent.id
        redirect_to unauthenticated_root_path, 
        flash: { alert: "You are not authorized to view this agreement." }
      end
    end
  end
  