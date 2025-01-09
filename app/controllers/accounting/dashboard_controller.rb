class Accounting::DashboardController < ApplicationController
  def index
    for_approvals
    request = Accounting::VoucherRequest.where(status: :pending)
    @check_req =request.where(payment_type: :check_voucher).order(created_at: :desc)
    @da_req =request.where(payment_type: :debit_advice).order(created_at: :desc)
    @journal_req =request.where(payment_type: :journal_voucher).order(created_at: :desc)
  end

  def home

  end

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
