class ProposalBenefit < ApplicationRecord
  belongs_to :proposal, polymorphic: true
  belongs_to :benefit


  def get_regular_life_rate
    total_life_rate = 0
    proposal.member_age_distributions.each do |age_distri|
      if age_distri.member_count > 0
        total_life_rate += (age_distri.gyrt_rate.life_rate * 1000) * age_distri.member_count
      end
    end
    return total_life_rate / proposal.member_age_distributions.sum(:member_count)
    # proposal.member_age_distributions.includes(:gyrt_rate).where(age: 17..67).sum(:life_rate) / member_age_distributions.where(age: 17..67).sum(:member_count)
  end
  
  def get_regular_add_rate
    (cov_amount * (GyrtRate.find_by(age: 18).add_rate * 1000)) / 1000
  end

  def get_regular_tpd_rate
    if proposal.ave_age > 0
      tpd_rate = GyrtRate.find_by(age: proposal.ave_age).tpd_rate
    else
      tpd_rate = GyrtRate.find_by(age: 18..65).sum(:tpd_rate) / GyrtRate.where(age: 18..65).count
    end

    (cov_amount / 1000) * (tpd_rate * 1000)
  end

  def get_regular_amr_rate
    (cov_amount * 4.8) / 1000
  end

  def get_natural_hib_rate
    rate = HibRate.find_by(min_age: ..proposal.ave_age, max_age: proposal.ave_age..).natural_rate

    cov_amount * rate
  end

  def get_accident_hib_rate
    rate = HibRate.find_by(min_age: ..proposal.ave_age, max_age: proposal.ave_age..).accident_rate

    cov_amount * rate
  end

  def get_burial_rate
    (cov_amount * get_regular_life_rate) / 1000
  end

  def set_benefit_premium
    self.prem = case benefit_id
    when 1 then (cov_amount / 1000) * get_regular_life_rate
    when 17 then get_regular_add_rate
    when 21 then get_regular_tpd_rate
    when 7 then get_regular_amr_rate
    when 12 then get_natural_hib_rate
    when 11 then get_accident_hib_rate
    when 10 then get_burial_rate
    else
      0
    end
  end

end
