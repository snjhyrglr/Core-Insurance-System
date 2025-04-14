class LoanInsurance::HistoryController < ApplicationController
  def index
    @coop_member = CoopMember.find(params[:coop_member_id])
    @loans = @coop_member.loans.order(effectivity_date: :desc).decorate
    @pagy, @loans = pagy(@loans, items: 10)
    @table_headers = [
      "Date Created",
      "Type",
      "Amount",
      "Effectivity",
      "Expiry",
      "Terms",
      "Release",
      "Maturity",
      "Insurance",
      "Status"
    ]
  end
end
