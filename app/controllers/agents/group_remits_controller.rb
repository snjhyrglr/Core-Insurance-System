class Agents::GroupRemitsController < ApplicationController
  def index
    @agent = current_user.userable
    @agreement= @agent.agreements
    paid_remit_ids = Treasury::CashierEntry.gyrt_payments(@agreement).pluck(:entriable_id) 
    @paid_premiums = Treasury::CashierEntry.gyrt_payments(@agreement)
                    .pluck("treasury_cashier_entries.entriable_id, SUM(payment_receipts.amount)")
                    .to_h.transform_values(&:to_f)

    # Get all the remits that are paid in the Treasury Cashier Entry and all other status from Group Remits, except paid
    base_scope = GroupRemit.where.not(status: "paid").or(GroupRemit.where(id: paid_remit_ids))

    @q = base_scope.ransack(params[:q])

    @gyrt_group_remits = @q.result.remittances
                         .where(agreement: @agreement)
                         .where("YEAR(created_at) = ?", 2025)
                        .order(created_at: :desc)

    if params[:status].present?
      remit_statuses = GroupRemit.statuses.keys
      if remit_statuses.include?(params[:status])
        @gyrt_group_remits = if params[:status] == "paid"
                               @gyrt_group_remits.where(id: paid_remit_ids)
                             else
                               @gyrt_group_remits.where(status: params[:status])
                             end
      end
    end

    @pagy, @filter_group_remits = pagy(@gyrt_group_remits)
  end  
end



