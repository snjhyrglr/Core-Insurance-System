class Claims::ClaimConfinement < ApplicationRecord
  belongs_to :process_claim, optional: true
  before_save :compute_amount

  def days_confinement
    (date_discharge - date_admit).to_i
  end

  def amount_confinement
    amount * days_confinement
  end

  def compute_amount
    @prod_benefits = self.process_claim.agreement_benefit.product_benefits
    @hib = @prod_benefits.joins(:benefit).where(benefits: { hib: 1 }).first
    self.terms = (date_discharge - date_admit).to_i
    self.terms = @hib.max_confinement if self.terms > @hib.max_confinement
    # raise 'errors'
    unless @hib.nil?
      if @hib.begin_confinement > 0
        self.amount = @hib.coverage_amount * self.terms
      else
        if self.terms > @hib.begin_confinement
          self.amount = @hib.coverage_amount * (self.terms - @hib.begin_confinement)
        else
          self.amount = 0
        end
      end
    end
  end
end
