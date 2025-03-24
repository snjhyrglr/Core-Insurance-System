class Treasury::ReportsController < ApplicationController
  def deposits_summary
    @q = Treasury::Account.bank_accounts
        .joins(:payment_receipts)
        .where(payment_receipts: {deposit_date: params[:date_from]..params[:date_to]})
        .distinct
        .ransack(params[:q])
    @banks = @q.result

    @pagy, @banks = pagy(@banks, items: 50)

    respond_to do |format|
      format.html
      format.xlsx {
        filename = "BANK_DEPOSIT_#{params[:type].upcase}.xlsx"
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def bank_deposit
    @bank = Treasury::Account.bank_accounts.find(params[:id])
    @invoices = Treasury::CashierEntry
                .joins(:payment_receipts)
                .where(payment_receipts: {
                  accountable: @bank,
                  deposit_date: params[:date_from]..params[:date_to]
                })

    @pagy, @invoices = pagy(@invoices, items: 50)
  end
end
