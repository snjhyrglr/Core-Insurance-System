class Treasury::ReportsController < ApplicationController
  def deposits_summary
    date_range = if params[:date_from].present? || params[:date_to].present?
                    params[:date_from]..params[:date_to]
                 else
                    Date.today.beginning_of_year..Date.today
                 end

    @banks = Treasury::Account.bank_accounts
            .joins(:payment_receipts)
            .where(payment_receipts: {deposit_date: date_range})
            .distinct

    @banks = @banks.where(name: params[:bank]) if params[:bank].present?
    @pagy, @banks = pagy(@banks, items: 50)

    respond_to do |format|
      format.html
      format.xlsx {
        filename = "BANK_DEPOSIT_REPORT.xlsx"
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  # def bank_deposit
  #   @bank = Treasury::Account.bank_accounts.find(params[:id])
  #   @invoices = Treasury::CashierEntry
  #               .joins(:payment_receipts)
  #               .where(payment_receipts: {
  #                 accountable: @bank,
  #                 deposit_date: params[:date_from]..params[:date_to]
  #               })

  #   @pagy, @invoices = pagy(@invoices, items: 50)
  # end

  def collection_index
    @invoices = Treasury::CashierEntry
                .with_payment_receipts(params[:date_from], params[:date_to])
                .by_plan(params[:product])
                .by_agent(params[:agent])

    @agents = Agent.joins(:cashier_entries).distinct.order(:last_name).map {|a| [a.to_s, a.id]}
    @plans = Plan.where.not(plan_type: :gyrt).map {|p| [p.name, p.id]} << ["GROUP YEARLY RENEWABLE TERM", "gyrt"]

    @pagy, @invoices = pagy(@invoices, items: 50)

    respond_to do |format|
      format.html
      format.xlsx {
        filename = "COLLECTION_REPORT.xlsx"
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def receivables
    @invoices = Treasury::CashierEntry
                .posted
                .where.missing(:payment_receipts)
                .within_or_date(params[:date_from], params[:date_to])
                .order(or_date: :desc)

    @pagy, @pagy_invoices = pagy(@invoices, items: 50)

    respond_to do |format|
      format.html
      format.xlsx {
        filename = "RECEIVABLES_REPORT.xlsx"
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end
end
