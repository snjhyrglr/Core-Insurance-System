class GyrtProposal < ApplicationRecord
  belongs_to :cooperative
  has_many :member_age_distributions
  has_many :proposal_benefits, as: :proposal

  accepts_nested_attributes_for :proposal_benefits, reject_if: :all_blank, allow_destroy: true

  attr_accessor :file


  def create_mortality_table(file)
    
    spreadsheet = Roo::Spreadsheet.open(file)
    
    spreadsheet.each_with_pagename do |sheet_name, sheet|
      next unless sheet_name == "MEMBERS"
      
      GyrtRate.all.each do |rate|
        mad = MemberAgeDistribution.find_or_initialize_by(gyrt_proposal: self, gyrt_rate: rate)
        mad.member_count = 0
        mad.distri_rate = 0
        mad.age = rate.age
        mad.save!
      end

      header = sheet.row(1)
      total_age = 0
      total_mem = 0

      (2..sheet.last_row).each_with_index do |i, index|
        row_data = Hash[[header, sheet.row(i)].transpose]

        age = ((Date.today - row_data['BIRTH_DATE']) / 365).round
        
       distri = member_age_distributions.find_by(age: age)
       distri.member_count += 1
       distri.distri_rate = (distri.gyrt_rate.life_rate * 1000) * distri.member_count
       distri.save!

       total_age += age
       total_mem += 1
      end

      self.update(ave_age: total_mem.zero? ? 0 : (total_age / total_mem).round, member_count: total_mem)

    end

    # proposal_benefits.each do |pb|
    #   pb.update(prem: pb.)
    # end

  end

  def sum_prem_loadings
    override = 9
    prem_tax = 0
    cont_margin = 10
    admin_cost = 15

    total_loadings = (1 - (coop_comm + agent_comm + override + prem_tax + cont_margin + admin_cost) / 100).round(2)

    return total_loadings
  end

  # def set_benefits_prem
  #   proposal_benefits.each do |ben|
  #     ben.set_benefit_premium
  #     ben.save
  #   end
  # end

  def update_total_prem
    proposal_benefits.each do |ben|
      ben.set_benefit_premium
      ben.save
    end

    self.update(total_prem: ((proposal_benefits.sum(:prem) / sum_prem_loadings) / 5).ceil * 5)
  end

end
