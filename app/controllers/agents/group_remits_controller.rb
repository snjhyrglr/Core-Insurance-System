class Agents::GroupRemitsController < ApplicationController
  def index
    @agent = current_user.userable
    # @batches = GroupRemit.gyrt_remit(@agent.id)

    @agent_gyrt_agreements = Agreement.gyrts.where(agent: @agent)
    @gyrt_group_remit = GroupRemit.where(agreement: @agent_gyrt_agreements, type: "Remittance")


    if params[:status].present?
      remit_statuses = GroupRemit.statuses.keys # Get all possible statuses
    
      if remit_statuses.include?(params[:status])
        @gyrt_group_remit = @gyrt_group_remit.where(status: params[:status])
      end
    end

    @pagy, @filter_group_remits = pagy(@gyrt_group_remit)
  end  
end 