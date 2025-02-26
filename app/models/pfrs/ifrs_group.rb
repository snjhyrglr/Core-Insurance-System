class Pfrs::IfrsGroup < ApplicationRecord

  has_many :pfrs_coverages, class_name: "Pfrs::Coverage"
  enum pfrs_type: {
         bba: 0,
         paa: 1,
       }

  def sum_premium(entry_date)
    self.pfrs_coverages.where("start_date < ? AND end_date >= ?", entry_date, entry_date).sum(:monthly_rate)
  end
  def sum_premium(entry_date)
    self.pfrs_coverages.where("start_date < ? AND end_date >= ?", entry_date, entry_date).sum(:monthly_rate)
  end

  def self.summary_monthly_rate(start_date, end_date)
    joins(:pfrs_coverages)
      .where("pfrs_coverages.start_date >= ? AND pfrs_coverages.end_date <= ?", start_date, end_date)
      .group("pfrs_groups.id, pfrs_groups.name")
      .sum("pfrs_coverages.monthly_rate")
  end
end
