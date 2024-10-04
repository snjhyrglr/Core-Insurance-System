class Claims::ClaimConfinement < ApplicationRecord
  belongs_to :process_claim, optional: true

  def days_confinement
    (date_discharge - date_admit).to_i
  end

  def amount_confinement
    amount * days_confinement
  end

  def compute_amount(amount)
    if @process_claim.agreement.plan.gyrt?
      self.amount = amount * @claim_confinement.terms
    else
      if self.terms > 3
        self.amount = amount * (@claim_confinement.terms - 3)
      else
        @claim_confinement.amount = 0
      end
    end
  end
end
