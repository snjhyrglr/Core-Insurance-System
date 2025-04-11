class Treasury::DebitAdvicesController < ApplicationController
  # GET /treasury/debit_advices
  def index
    @q = Accounting::DebitAdvice.approved
        .by_status(params[:status])
        .order(created_at: :desc)
        .ransack(params[:q])

    @debit_advices = @q.result
    @debit_advices = @debit_advices.pending_payout if params[:req].present?
    @pagy, @debit_advices = pagy(@debit_advices, items: 10)
  end
end
