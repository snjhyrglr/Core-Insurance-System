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
    binding.pry
    (cov_amount * (GyrtRate.find_by(age: 18).add_rate * 1000)) / 1000
  end

  def get_regular_tpd_rate
    (cov_amount / 1000) * (GyrtRate.find_by(age: proposal.ave_age).tpd_date * 1000)
  end

  def set_benefit_premium
    self.prem = case benefit_id
    when 1 then (cov_amount / 1000) * get_regular_life_rate
    when 17 then get_regular_add_rate
    when 21 then (cov_amount / 1000) * get_regular_tpd_rate
    else
      0
    end
  end

end
