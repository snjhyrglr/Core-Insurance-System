class GroupProposal < ApplicationRecord
  belongs_to :cooperative
  belongs_to :plan
  belongs_to :plan_unit
  # belongs_to :
  belongs_to :creator, polymorphic: true
  has_one :agreement_proposal, dependent: :destroy
  has_one :agreement, through: :agreement_proposal
  
  # accepts_nested_attributes_for :agreement

  validates_presence_of :cooperative, :plan, :plan_unit

  attr_accessor :team, :comm_type, :remit_type, :coop_sf, :agent_sf


  def create_agreement(ctr, team_id=nil, comm_type=nil, remit_type=nil, coop_sf=nil, agent_sf=nil)        
    agreement = self.build_agreement(
      cooperative: self.cooperative,
      plan: self.plan,
      agent: self.creator, # change value to actual agent_id
      moa_no: "#{self.plan.acronym}-#{self.cooperative.acronym}-#{ctr}",
      entry_age_from: self.plan.entry_age_from,
      entry_age_to: self.plan.entry_age_to,
      exit_age: self.plan.exit_age,
      contestability: 12,
      minimum_participation: self.plan.min_participation,
      # @agreement.proposal_id = @group_proposal.id     # default
      nel: 25000,     # default value
      nml: 2000000,   # default value
      coop_sf: coop_sf,   # change this value
      agent_sf: agent_sf,   # change this value
      anniversary_type: "Single",
      team_id: team_id,
      comm_type: comm_type,
      remit_type: remit_type,
      moa_name: "#{self.plan.acronym}-#{self.cooperative.acronym}-#{ctr}"
    )
    if self.plan.acronym == "KOOPamilya" #KOOPamilya
      abs = KoopamilyaAb.where(insured_type: :principal)

      abs.each do |ab|
        agreement_benefits = agreement.agreement_benefits.build(
          name: ab.name,
          min_age: ab.min_age,
          max_age: ab.max_age,
          insured_type: ab.insured_type,
          exit_age: ab.exit_age,
          with_dependent: ab.principal? ? true : false
        )
        prem = 480
        pbs = ab.koopamilya_pbs.each do |ub|
        # self.plan_unit.unit_benefits.each do |ub|
          pb = agreement_benefits.product_benefits.build(
            coverage_amount: ub.coverage_amount,
            benefit: ub.benefit,
            premium: ab.principal? && ub.benefit.id == 1 ? prem : 0
          )
        end

        dep = KoopamilyaAb.where.not(insured_type: :principal).where(groupings: ab.groupings)
        dep.each do |db|
          rel = Relationship.find(db.insured_type_before_type_cast - 1)
          dep_ben = agreement.agreement_benefits.build(
            name: rel.name,
            min_age: db.min_age,
            max_age: db.max_age,
            insured_type: db.insured_type,
            exit_age: db.exit_age,
            principal: agreement_benefits,
            relationship: rel
          )
          pbs_new = db.koopamilya_pbs.each do |ub_new|
          # self.plan_unit.unit_benefits.each do |ub|
            pb_new = dep_ben.product_benefits.build(
              coverage_amount: ub_new.coverage_amount,
              benefit: ub_new.benefit,
              premium: 0
            )
          end
          dep_ben.save!
        end
      end
    
    #SIP
    elsif self.plan.acronym == "SIP"
      abs = SipAb.where(insured_type: :principal)
      abs.each do |ab|
        agreement_benefit = agreement.agreement_benefits.build(
          name: ab.name,
          min_age: ab.min_age,
          max_age: ab.max_age,
          insured_type: ab.insured_type,
          exit_age: ab.exit_age,
          with_dependent: false
        )
        # ab.sip_pbs.where(plan_unit_id: self.plan_unit_id).each do |pb|
        prem = case ab.exit_age
        when 65 then 0
        else
          self.plan_unit.total_prem
        end
        self.plan_unit.unit_benefits.each do |pb|
          prod_benefit = agreement_benefit.product_benefits.build(
            coverage_amount: pb.coverage_amount,
            premium: pb.benefit_id == 1 ? prem : 0,
            benefit: pb.benefit
          )

        end
      end

    elsif self.plan.acronym == "SII" #SII
      annual_rate = 10 #per annum
      loan_rate = agreement.loan_rates.build(
        min_age: agreement.entry_age_from,
        max_age: agreement.entry_age_to,
        annual_rate: annual_rate,
        monthly_rate: (annual_rate / 12),
        min_amount: 1,
        max_amount: 300000,
        coop_sf: 10, #change value
        agent_sf: 0, #change value
        nel: 25000, #default nel
        nml: 2000000, #default nml
        contestability: 12
      )
      agreement.cooperative.loans.build(name: "SII", description: "For SII Plan", for_sii: true)

    elsif self.plan.acronym == "YES"
      #YES
      [
        ["Regular", 18, 70], 
        ["Overage1", 71, 90],
        ["Overage2", 91, 99],
      ].each do |principal|
        agreement_benefits = agreement.agreement_benefits.build(
          name: principal[0],
          plan: self.plan,
          min_age: principal[1],
          max_age: principal[2],
          insured_type: 1,
          exit_age: principal[2]
        )
        prem = self.plan_unit.total_prem
        u_benefits = case principal[0]
          when "Regular" then plan_unit.unit_benefits
          when "Overage1" then plan_unit.unit_benefits.where(benefit_id: [1, 18, 19, 16, 10])
          when "Overage2" then plan_unit.unit_benefits.where(benefit_id: [1, 19, 16, 10])
        end
        u_benefits.each do |ub|
          pb = agreement_benefits.product_benefits.build(
            coverage_amount: ub.coverage_amount,
            benefit: ub.benefit,
            premium: ub.benefit_id == 1 ? prem : 0,
            max_confinement: ub.benefit.hib? ? 30 : 0, 
            begin_confinement: ub.benefit.hib? ? 4 : 0 
          )
        end
      end
    elsif self.plan.acronym == "GBLISS"
      #GBLISS
      [
        ["Regular", 18, 65], 
        ["Overage", 66, 69]
      ].each do |principal|
        agreement_benefits = agreement.agreement_benefits.build(
          name: principal[0],
          plan: self.plan,
          min_age: principal[1],
          max_age: principal[2],
          insured_type: 1,
          exit_age: principal[2]
        )
        prem = self.plan_unit.total_prem
        u_benefits = case principal[0]
          when "Regular" then plan_unit.unit_benefits
          when "Overage" then plan_unit.unit_benefits.where(benefit_id: [1, 10])
        end
        u_benefits.each do |ub|
          pb = agreement_benefits.product_benefits.build(
            coverage_amount: ub.coverage_amount,
            benefit: ub.benefit,
            premium: ub.benefit_id == 1 ? prem : 0,
            max_confinement: ub.benefit.hib? ? 30 : 0, 
            begin_confinement: ub.benefit.hib? ? 4 : 0 
          )
        end
      end
    elsif self.plan.acronym == "I-CARD"
      agreement_benefits = agreement.agreement_benefits.build(
        name: "PRINCIPAL (18-65)",
        min_age: 18,
        max_age: 65,
        insured_type: 1,
        exit_age: 65
      )
      prem = self.plan_unit.total_prem
      plan_unit.unit_benefits.each do |ub|
        pb = agreement_benefits.product_benefits.build(
          coverage_amount: ub.coverage_amount,
          benefit: ub.benefit,
          premium: ub.benefit_id == 2 ? prem : 0,
          main: ub.benefit_id == 2 ? true : false
        )
      end
    end
    return agreement
  end

end
