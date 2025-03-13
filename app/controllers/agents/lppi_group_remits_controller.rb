class Agents::LppiGroupRemitsController < ApplicationController
  def index
    @agent = current_user.userable
    @agreement = @agent.agreements

    # Fetch paid remit IDs from Treasury::CashierEntry
    paid_remit_ids = Treasury::CashierEntry.lppi_payments(@agreement).pluck(:entriable_id)
    @paid_premiums = Treasury::CashierEntry.lppi_payments(@agreement)
                    .pluck("treasury_cashier_entries.entriable_id, SUM(payment_receipts.amount)")
                    .to_h.transform_values(&:to_f)



    # Filter the base dataset to exclude "paid" unless verified by CashierEntry
    base_scope = GroupRemit.where.not(status: "paid").or(GroupRemit.where(id: paid_remit_ids))

    # Apply Ransack search only to the filtered dataset
    @q = base_scope.ransack(params[:q])
    @lppi_group_remits = @q.result.loan_remits
                        .where(agreement: @agreement)
                        .where("YEAR(date_submitted) = ?", 2025)
                        .order(created_at: :desc)
    # Handle status filtering
    if params[:status].present?
      remit_statuses = GroupRemit.statuses.keys
      if remit_statuses.include?(params[:status])
        if params[:status] == "paid"
          @lppi_group_remits = @lppi_group_remits.where(id: paid_remit_ids, status: "paid")
        else
          @lppi_group_remits = @lppi_group_remits.where(status: params[:status])
        end
      end
    end

    @pagy, @filter_group_remits = pagy(@lppi_group_remits)
  end
end
