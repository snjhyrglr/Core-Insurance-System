class LppiProposal < ApplicationRecord
  attr_accessor :overage_list, :max_allowed_comm

  belongs_to :cooperative
  belongs_to :creator, polymorphic: true
  belongs_to :editor, polymorphic: true, optional: true

  OVERAGE_LIST = [
    ['66-70', 1],
    ['66-75', 2],
    ['66-80', 3],
  ]

  def compute_net_premium_rate
    total_net_prem_rate = total_regular_rate - (total_regular_rate * (coop_comm_regular / 100))
    return total_net_prem_rate
  end

  def get_rider_net_rate
    total_net_prem = compute_net_premium_rate
    num = 0
    if total_net_prem < 12
      num = 1
    else
      num = 2
    end
    rider_rate = LppiRateMatrix.find((LppiRateMatrix.find_by(min_annual_rate: ..total_net_prem, max_annual_rate: total_net_prem..).id).to_i - num)
  end

  def get_life_net_rate
    ctr = 0

    total_net_prem = compute_net_premium_rate
    add_rate = get_rider_net_rate if with_add == true
    tpd_rate = get_rider_net_rate if with_tpd == true

    ctr += 1 if with_add == true
    ctr += 1 if with_tpd == true
    
    self.regular_rate = total_net_prem - (add_rate&.annual_rate_add.to_s.to_f + tpd_rate&.annual_rate_tpd.to_s.to_f)
    life_comm = LppiRateMatrix.find_by(min_annual_rate: ..self.regular_rate, max_annual_rate: self.regular_rate..)&.max_allowed_comm 

    if [life_comm, add_rate&.max_allowed_comm.to_s.to_f, tpd_rate&.max_allowed_comm.to_s.to_f].uniq.length == 1
      self.agent_comm_regular = life_comm
    else
      life_amt = regular_rate * (life_comm / 100)
      add_amt = add_rate&.annual_rate_add.to_s.to_f * (add_rate&.max_allowed_comm.to_s.to_f / 100)
      tpd_amt = tpd_rate&.annual_rate_add.to_s.to_f * (tpd_rate&.max_allowed_comm.to_s.to_f / 100)
      total_amt = life_amt + add_amt + tpd_amt

      self.agent_comm_regular = (total_amt / total_net_prem) * 100
    end
    # self.agent_comm_regular = (LppiRateMatrix.find_by(min_annual_rate: ..self.regular_rate, max_annual_rate: self.regular_rate..)&.max_allowed_comm + add_rate.max_allowed_comm.to_s.to_f + tpd_rate.max_allowed_comm.to_s.to_f) / (ctr + 1)
  end

  def add_benefit
    return "ADD" if with_add == true
  end

  def tpd_benefit
    return "TPD" if with_tpd == true
  end
end
