class Agreement < ApplicationRecord
  mount_uploader :masterlists, MasterlistUploader

  has_paper_trail # track all changes to the model
  validates_presence_of :cooperative_id, :plan_id# , :team_id, :comm_type, :agent_id, :moa_name, :remit_type
  validates_presence_of :entry_age_from, :entry_age_to, :exit_age, :contestability, :nel, :nml, :anniversary_type,
                        :coop_sf, :agent_sf, :minimum_participation, if: :group_insurance?

  attr_accessor :unit

  Comm_type = ['Gross Commission', 'Net Commission']
  Anniversary = ['Single', 'Multiple', '12 Months']

  belongs_to :plan, optional: true
  belongs_to :agent, optional: true
  belongs_to :cooperative, optional: true
  has_one :geo_region, through: :cooperative
  has_one :branch, through: :geo_region
  belongs_to :team, optional: true
  belongs_to :creator, class_name: 'User', foreign_key: 'creator_id', optional: true
  belongs_to :editor, class_name: 'User', foreign_key: 'editor_id', optional: true


  has_many :agreement_benefits, dependent: :destroy
  has_many :product_benefits, through: :agreement_benefits
  has_many :benefits, through: :product_benefits
  has_many :emp_agreements, dependent: :destroy
  has_many :employees, through: :emp_agreements
  has_many :teams, through: :emp_agreements
  has_many :group_remits
  has_many :process_claims, class_name: 'Claims::ProcessClaim', dependent: :destroy
  has_many :claim_type_agreements, class_name: 'Claims::ClaimTypeAgreement', dependent: :destroy
  has_many :anniversaries, dependent: :destroy
  has_many :agreements_coop_members
  has_many :coop_members, through: :agreements_coop_members
  # has_many :coop_members, through: :cooperative #commented this line due to error when deleting batch in group_remits
  has_many :loan_rates, class_name: 'LoanInsurance::Rate', dependent: :destroy
  has_many :special_arrangements, dependent: :destroy
  has_many :denied_members
  has_one :agreement_proposal, dependent: :destroy
  has_one :group_proposal, through: :agreement_proposal
  has_many :targets, through: :agent
  has_many :plans


  accepts_nested_attributes_for :agreement_benefits, reject_if: :all_blank, allow_destroy: true
  accepts_nested_attributes_for :loan_rates, reject_if: :all_blank, allow_destroy: true
  accepts_nested_attributes_for :special_arrangements, reject_if: :all_blank, allow_destroy: true
  accepts_nested_attributes_for :emp_agreements, reject_if: :all_blank, allow_destroy: true

  delegate :acronym, to: :plan, prefix: true

  scope :with_moa_like, -> (filter) { where('moa_no LIKE ?', "%#{filter}%") }
  scope :gyrt, -> { find {|a| a.plan.acronym.include?('GYRT')} }
  scope :lppi, -> { find {|a| a.plan.acronym == 'LPPI'} }
  scope :sii, -> { find {|a| a.plan.acronym == 'SII'} }
  scope :no_rates, -> {
    left_joins(:loan_rates, :agreement_benefits)
    .where(loan_rates: { agreement_id: nil })
    .where(agreement_benefits: { agreement_id: nil })
  }

  scope :with_rates, -> {
    left_joins(:loan_rates, :agreement_benefits)
      .where.not(loan_rates: { id: nil })
      .or(where.not(agreement_benefits: { id: nil }))
      .distinct
  }

  scope :gyrts, -> { joins(:plan).where('plans.acronym LIKE ?', '%GYRT%') }
  scope :lppis, -> { joins(:plan).where(plans: {acronym: 'LPPI'} )}

  scope :qc_moas, -> { joins(:team).where(team: {name: 'Underwriting Life - Quezon City'}) }
  scope :nl_moas, -> { joins(:team).where(team: {name: 'Underwriting Life - North Luzon'}) }
  scope :ilo_moas, -> { joins(:team).where(team: {name: 'Underwriting Life - Iloilo'}) }
  scope :dvo_moas, -> { joins(:team).where(team: {name: 'Underwriting Life - Davao'}) }
  scope :cdo_moas, -> { joins(:team).where(team: {name: 'Underwriting Life - Cagayan de Oro'}) }

  scope :per_territory, -> (current_user) {
    case current_user.userable.department_id
      when 30 then qc_moas.or(nl_moas)
      when 31 then ilo_moas
      when 32 then dvo_moas.or(cdo_moas)
    end
  }

  def self.ransackable_associations(auth_object = nil)
    super + ['cooperative']
  end

  def self.ransackable_attributes(auth_object = nil)
    super + ['name']
  end

  ransack_alias :agreement_cooperative_name, :cooperative_name


  # * Class Methods *#

  def self.check_agreement(cooperative, plan)
    find_by(cooperative: cooperative, plan: plan)
  end

  def self.get_team_agreements(current_user)
    includes(:emp_agreements).where(emp_agreements: { team: current_user.teams })
  end

  def self.filtered(params)
    joins(:cooperative, :plan)
    .where('cooperatives.name LIKE ? OR plans.name LIKE ? OR agreements.moa_no LIKE ? OR plans.acronym LIKE ?', "%#{params}%", "%#{params}%", "%#{params}%", "%#{params}%")
  end

  def self.agreement_init(coop, agreements)
    agreement = agreements[coop.id]
    unless agreement
      puts "WARNING: No agreement found for cooperative: #{coop.name} (ID: #{coop.id})"
      return nil
    end
    agreement
  end

  # * Instance Methods *#

  def to_s
    "#{plan}#{moa_name.present? ? " - #{moa_name}" : ''}"
  end

  def coop_name
    "#{cooperative&.name} - #{plan&.acronym}"
  end

  def add_units(plan_unit)
    # plan_unit = PlanUnit.find_by(id: plan_unit)

    if plan_unit.plan.acronym == 'SIP'
      abs = SipAb.where(insured_type: :principal)
      abs.each do |ab|
        agreement_benefit = agreement_benefits.build(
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
          plan_unit.total_prem
        end
        plan_unit.unit_benefits.each do |pb|
          prod_benefit = agreement_benefit.product_benefits.build(
            coverage_amount: pb.coverage_amount,
            premium: pb.benefit_id == 1 ? prem : 0,
            benefit: pb.benefit
          )
        end
      end
    elsif plan_unit.plan.acronym == 'GBLISS'
      [
        ['Regular', 18, 65],
        ['Overage', 66, 69]
      ].each do |principal|
        agreement_benefits = self.agreement_benefits.build(
          name: principal[0],
          plan: self.plan,
          min_age: principal[1],
          max_age: principal[2],
          insured_type: 1,
          exit_age: principal[2]
        )
        prem = plan_unit.total_prem
        u_benefits = case principal[0]
          when 'Regular' then plan_unit.unit_benefits
          when 'Overage' then plan_unit.unit_benefits.where(benefit_id: [1, 10])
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
    elsif plan_unit.plan.acronym == 'YES'
      [
        ['Regular', 18, 70],
        ['Overage1', 71, 90],
        ['Overage2', 91, 99],
      ].each do |principal|
        agreement_benefits = self.agreement_benefits.build(
          name: principal[0],
          plan: self.plan,
          min_age: principal[1],
          max_age: principal[2],
          insured_type: 1,
          exit_age: principal[2]
        )
        prem = plan_unit.total_prem
        u_benefits = case principal[0]
          when 'Regular' then plan_unit.unit_benefits
          when 'Overage1' then plan_unit.unit_benefits.where(benefit_id: [1, 18, 19, 16, 10])
          when 'Overage2' then plan_unit.unit_benefits.where(benefit_id: [1, 19, 16, 10])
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
    elsif plan_unit.plan.acronym == 'KOOPamilya'
      abs = KoopamilyaAb.where(insured_type: :principal)
      abs.each do |ab|
        agreement_benefits = self.agreement_benefits.build(
          name: ab.name,
          plan: self.plan,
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
    end
  end

  # * Conditional Methods *#

  def anniversary_type_12_months?
    anniversary_type.nil? or anniversary_type.downcase == '12 months'
  end

  def anniversary_type_single?
    anniversary_type.downcase == 'single'
  end

  def gyrt_ranking?
    ["GYRTBR", "GYRTFR"].include?(plan.acronym.upcase)
  end

  # def is_lppi?
  #   plan.acronym == "LPPI"
  # end

  # * Getter Methods *#

  def get_rate_min_age
    loan_rates.minimum(:min_age)&.then { |min_age| min_age - 1 }
    # loan_rates.minimum(:min_age) - 1
  end

  def get_rate_max_age
    loan_rates.maximum(:max_age)&.then { |max_age| max_age + 1 }
    # loan_rates.maximum(:max_age) + 1
  end

  # def get_team
  #   emp_agreements.find_by(active: true).team
  # end

  # filters anniversaries based on a given set of expiry dates and coop_branch
  def get_filtered_anniversaries(coop_branch_id = nil)
    anniversaries.reject do |anniv|
      aniv_date = anniv.anniversary_date.strftime('%m-%d')

      if coop_branch_id.present?
        group_remits.where(coop_branch_id: coop_branch_id).expiry_dates.include?(aniv_date)
      else
        group_remits.expiry_dates.include?(aniv_date)
      end
    end
  end

  def active_group_remits
    group_remits.select { |gr| gr.active? }
  end

  def expired_group_remits
    group_remits.select { |gr| gr.expired? }
  end

  def renewed_group_remits
    group_remits.where(status: :renewed)
  end

  def get_current_batch_remit
    if anniversary_type_12_months?
      group_remits.find_by(type: 'BatchRemit', effectivity_date: Date.today.beginning_of_month)
    elsif anniversary_type_single?
      group_remits.find_by(type: 'BatchRemit')
    end
  end

  def group_insurance?
    self.plan.present? && self.plan.acronym.include?('GYRT')
  end

  def check_dependents?
    agreement_benefits.find_by(insured_type: :principal)&.with_dependent?
  end
end
