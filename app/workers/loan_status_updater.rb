require "sidekiq-scheduler"

class LoanStatusUpdater
  include Sidekiq::Job

  def perform
    expired_loans = LoanInsurance::Batch.where.not(status: [:terminated, :expired]).where("expiry_date <= ?", Date.current).includes(coop_member: :member)

    expired_loans.update_all(status: :expired)

    expired_loans.each do |loan|
      member = loan.coop_member.member
      member.update!(total_loan_amount: member.total_loan_amount - loan.loan_amount)
      member.update!(for_reinsurance: false) if member.total_loan_amount < 550_000
    end
  end

end
