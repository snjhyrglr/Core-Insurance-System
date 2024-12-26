class ReinsuranceMember < ApplicationRecord
  belongs_to :reinsurance
  belongs_to :member
  has_many :reinsurance_batches, dependent: :destroy
  has_many :batches, class_name: "LoanInsurance::Batch", through: :reinsurance_batches


  def sum_loan_amount
    # self.reinsurance_batches.joins(:batch).sum(:loan_amount)
    self.batches.sum(:loan_amount)
  end

  def sum_loan_amount_per_month(date_start, date_end)
    self.batches.where("(loan_insurance_batches.effectivity_date <= ? and loan_insurance_batches.expiry_date >= ?) OR (loan_insurance_batches.effectivity_date <= ? and loan_insurance_batches.expiry_date >= ?)", date_start, date_start, date_end, date_end).where("loan_insurance_batches.insurance_status = ?", :approved).sum(:loan_amount)
  end

  def mem_details(val)
    case val
    when "last" then member.last_name
    when "first" then member.first_name
    when "middle" then member.middle_name
    when "suffix" then member.suffix
    when "bday" then member.birth_date
    end
  end
end
