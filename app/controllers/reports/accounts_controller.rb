class Reports::AccountsController < ApplicationController
  def index
  end

  def trial_balance
    # if params[:commit].present?
    #   # current_user.userable.delete_uploaded_report

    #   if params[:date_from].present? && params[:date_to].present?
    #     Treasury::Account.trial_balance_pdf(current_user.userable.id, params[:date_from], params[:date_to])

    #     redirect_to trial_balance_reports_accounts_path, notice: "Report is being generated. Please wait for a moment."
    #   else
    #     redirect_to trial_balance_reports_accounts_path, alert: "Please select date range"
    #   end
    # end
    @date_range = (params[:date_from]..params[:date_to]) if params[:date_from].present? && params[:date_to].present?
    klass = params[:category_type] == "Nonlife" ? Nonlife::Treasury::Account : Treasury::Account
    @accounts = klass.child_accounts
                     .with_total_debit_and_credit(@date_range)

    @total_debit = @accounts.sum(&:total_debit)
    @total_credit = @accounts.sum(&:total_credit)

    respond_to do |format|
      format.html
      format.xlsx {

        filename = "TRIAL_BALANCE.xlsx"
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end
end
