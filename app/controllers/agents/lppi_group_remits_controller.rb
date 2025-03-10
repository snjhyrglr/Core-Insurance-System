class Agents::LppiGroupRemitsController < ApplicationController
  def index
    @agent = current_user.userable
    @agreement = @agent.agreements
  
    # Ensure we join lon_batches for filtering
    @lppi_group_remits = GroupRemit.loan_remits.where(agreement: @agreement)

   
    if params[:status].present?
      remit_statuses = GroupRemit.statuses.keys # Get all possible statuses
    
      if remit_statuses.include?(params[:status])
        @lppi_group_remits = @lppi_group_remits.where(status: params[:status])
      end
    end
    



    @pagy, @filter_group_remits = pagy(@lppi_group_remits)
  

  end
  
  

end
