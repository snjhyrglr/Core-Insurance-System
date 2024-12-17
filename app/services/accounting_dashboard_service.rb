class AccountingDashboardService
  def initialize(params, current_user)
    @params = params
    @current_user = current_user
  end

  def requests
    pending_requests = Accounting::VoucherRequest.pending

    [
      { collection: pending_requests.check_voucher, type: :check_voucher },
      { collection: pending_requests.journal_voucher, type: :journal_voucher },
      { collection: pending_requests.debit_advice, type: :debit_advice }
    ]
  end

  def vouchers
    [
      { collection: query_vouchers(Accounting::Check), type: :check },
      { collection: query_vouchers(Accounting::Journal), type: :journal },
      { collection: query_vouchers(Accounting::DebitAdvice), type: :debit_advice }
    ]
  end

  private

  def query_vouchers(model)
    model.within_date_voucher(@params[:date_from], @params[:date_to])
         .by_employee(@current_user.userable)
  end
end
