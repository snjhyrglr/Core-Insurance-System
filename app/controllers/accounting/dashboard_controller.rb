class Accounting::DashboardController < ApplicationController
  def for_approval
    @for_approvals = initialize_for_approvals
    @headers = ["Voucher No.", "Date", "Payee", "Amount", "Status"]
  end

  private

  def initialize_for_approvals
    check_for_approval = Accounting::Check.for_approval
    da_for_approval = Accounting::DebitAdvice.for_approval
    journal_for_approval = Accounting::Journal.for_approval

    (check_for_approval + da_for_approval + journal_for_approval).sort_by(&:date_voucher)
  end
end
