class GeoRegion < ApplicationRecord
  has_many :geo_provinces
  belongs_to :branch
  has_many :cooperatives
  has_many :agreements, through: :cooperatives
  has_many :group_remits, through: :agreements 
  has_many :loan_batches, through: :group_remits, class_name: "LoanInsurance::Batch"
  has_many :targets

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

  def get_total_target(fy, pi)
    @plan = Plan.find(pi)
    if fy.present?
      @fiscal_year = FiscalYear.find(fy)
    else 
      @fiscal_year = FiscalYear.current
    end
    targets.where(plan: @plan, fiscal_year: @fiscal_year).sum(:amount)
  end
end
