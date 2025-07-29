require "sidekiq-scheduler"

class LoanStatusUpdater
  include Sidekiq::Job

  def perform
    # expired_loans = LoanInsurance::Batch.where.not(status: [:terminated, :expired]).where("expiry_date <= ?", Date.current).includes(coop_member: :member)
    expired_loans = LoanInsurance::Batch.where(status: [nil])
                                        .or(LoanInsurance::Batch.where.not(status: [:expired, :terminated]))
                                        .where("expiry_date < ?", Date.current)

    expired_loans.update_all(status: :expired)

    expired_loans.each do |loan|
      member = loan.coop_member.member
      member.update!(total_loan_amount: member.total_loan_amount - loan.loan_amount)
      member.update!(for_reinsurance: false) if member.total_loan_amount < 550_000
    end
  end

end
