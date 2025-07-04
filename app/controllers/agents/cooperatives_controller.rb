class Agents::CooperativesController < ApplicationController
    before_action :set_agent
    before_action :authenticate_agent

    def index  
        @agent = current_user.userable
        scoped_coops = Cooperative.for_agent(@agent)
      
        @q = scoped_coops.ransack(params[:q])
        @pagy, @cooperatives = pagy(@q.result(distinct: true), items: 10)
      end
      

      def remittance
        @agent = Agent.find(params[:agent_id])
        @cooperative = Cooperative.find(params[:id])
      
        if params[:q].present?
          query = params[:q].strip
      
          # Pagy Meilisearch search
          result = GroupRemit.pagy_search("", {
            filter: "searchable_or_no = '#{query}' OR name = '#{query}'"
          })
      
          # Paginate and assign
          @pagy, @group_remits = pagy_meilisearch(result, items: 5)
      
        else
          # Regular ActiveRecord pagy
          scope = GroupRemit
                    .joins(:agreement)
                    .where(agreements: { cooperative_id: @cooperative.id })
                    .order(id: :desc)
      
          @pagy, @group_remits = pagy(scope, items: 5)
        end
      end
      
      
      
    
    def coop_members

        @cooperative = Cooperative.find(params[:id])
        @members = @cooperative.coop_members

    end
    
      
    def show
        @cooperative = Cooperative.find(params[:id])
        @agreements = @agent.agreements.where(deleted: 0, cooperative: @cooperative)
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
