class Agents::LppiGroupRemitsController < ApplicationController
  def index
    @agent = current_user.userable
    @agreement = @agent.agreements
  
    # Ensure we join lon_batches for filtering
    @lppi_group_remits = GroupRemit.loan_remits.where(agreement: @agreement)

    # @approved_status = @lppi_group_remits.joins(:loan_batches)
    #                     .where(loan_batches: { insurance_status: :approved })
    #                     .distinct
    # if params[:status].present?
    
    #   remit_status = GroupRemit.statuses.keys 


    #   @lppi_group_remits = case params[:status]
      

    #   when case params[:status] = remit_status then @lppi_group_remits.where(status: remit_status)


    #   # when "paid" then @lppi_group_remits.where(status: :paid) 
    #   # when "under_review" then @lppi_group_remits.where(status: :under_review) 
    
    #   end

   
    # end

    if params[:status].present?
      remit_statuses = GroupRemit.statuses.keys # Get all possible statuses
    
      if remit_statuses.include?(params[:status])
        @lppi_group_remits = @lppi_group_remits.where(status: params[:status])
      end
    end
    



    @pagy, @filter_group_remits = pagy(@lppi_group_remits)
  

  end
  
  

end
