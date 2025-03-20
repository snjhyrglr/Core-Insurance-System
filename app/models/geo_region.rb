class GeoRegion < ApplicationRecord
  has_many :geo_provinces
  belongs_to :branch
  has_many :cooperatives
  has_many :agreements, through: :cooperatives
  has_many :group_remits, through: :agreements
  has_many :batch_group_remits, through: :group_remits
  has_many :loan_batches, through: :group_remits, class_name: "LoanInsurance::Batch"
  has_many :batches, through: :batch_group_remits
  has_many :targets
  has_many :process_claims, through: :agreements
  def to_s
    name
  end

  def get_total_lppi_premium(fy)
    if fy.present?
      @fiscal_year = FiscalYear.find(fy)
    else 
      @fiscal_year = FiscalYear.current
    end
    loan_batches.where(created_at: @fiscal_year.start_date..@fiscal_year.end_date).sum(:premium)
  end

  def get_group_premiums(fy, plan_id)
    @plan = Plan.find(plan_id)
    if fy.present?
      @fiscal_year = fy
    else 
      @fiscal_year = FiscalYear.current
    end
    batches.where(created_at: @fiscal_year.start_date..@fiscal_year.end_date).sum(:premium)
  end

  def get_total_target(fy, pi)
    @plan = Plan.find(pi)
    if fy.present?
      @fiscal_year = FiscalYear.find(fy)
    else 
      @fiscal_year = FiscalYear.current
    end
    targets.where(plan: @plan, fiscal_year: @fiscal_year).sum(:amount)
  end

  def get_claims_amount(plan_id)
    @plan = Plan.find(plan_id)
    process_claims.joins(:agreement)
                  .joins(:claim_coverages)
                  .where(agreement: { plan: @plan  })
                  .where(claim_coverages: { status: "Approved"}).sum(:amount_cover)
  end


end
