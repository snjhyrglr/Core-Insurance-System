class Agents::LppiGroupRemitsController < ApplicationController
  def index
    @agent = current_user.userable
    @agreement = @agent.agreements

    # Base query (all records)
    @lppi_group_remits = GroupRemit.loan_remits.where(agreement: @agreement)

    # Handle status filtering
    if params[:status].present?
      remit_statuses = GroupRemit.statuses.keys

      if remit_statuses.include?(params[:status])
        if params[:status] == "paid"
          # Only fetch 'paid' remits from CashierEntry
          paid_remit_ids = Treasury::CashierEntry.lppi_payments(@agreement).pluck(:entriable_id)
          @lppi_group_remits = @lppi_group_remits.where(id: paid_remit_ids)
        else
          @lppi_group_remits = @lppi_group_remits.where(status: params[:status])
        end
      end
    else
      # For 'all' records, ensure paid remits are filtered via CashierEntry
      paid_remit_ids = Treasury::CashierEntry.lppi_payments(@agreement).pluck(:entriable_id)
      @lppi_group_remits = @lppi_group_remits.where.not(status: "paid").or(GroupRemit.where(id: paid_remit_ids)).order(created_at:  :desc)
    end

    @pagy, @filter_group_remits = pagy(@lppi_group_remits)
  end
end
