class Batch < ApplicationRecord
  self.table_name = "batches"

  include Calculate
  attr_accessor :rank, :encoded_premium, :unit

  # validates_presence_of :effectivity_date, :expiry_date, :premium, :coop_sf_amount, :age, :agent_sf_amount, :coop_member_id
  # before_validation :check_eff_and_exp_dates

  before_validation :check_expiry_date

  enum status: {
    recent: 0, # change to New
    renewal: 1,
    transferred: 2,
    reinstated: 3,
    for_reconsideration: 4, # reconsider
    reloan: 5,
    terminated: 6, # cancel coverage
    expired: 7, # remove
    migrated: 8 #  migrated from old system
  }

  enum insurance_status: {
    approved: 0,
    denied: 1,
    pending: 2,
    for_review: 3,
    md_recom: 4,
    encoded: 5, # default insurance_status upon encoding
    with_discrepancy: 6,
    reconsidered: 7
  }

  enum payment_category: {
    regular: 0,
    under_payment: 1,
    over_payment: 2
  }

  DEFAULT_DATE_NO_BDAY = "0001-01-01"

  scope :filter_by_member_name, ->(name) {
    joins(coop_member: :member)
      .where("members.first_name LIKE :name OR members.last_name LIKE :name", name: "%#{name}%")
  }
  scope :coop_member, -> { joins(:member).where("members.coop_member = ?", true) }
  scope :paid_coverages, -> { approved.joins(invoice: :payment_receipts).where(payment_receipts: {status: :posted}) }

  belongs_to :coop_member
  belongs_to :member, optional: true
  belongs_to :agreement_benefit, optional: true, counter_cache: true
  belongs_to :invoice, class_name: "Treasury::CashierEntry", foreign_key: "invoice_id", optional: true
  belongs_to :creator, polymorphic: true, optional: true
  belongs_to :editor, polymorphic: true, optional: true


  has_one :cooperative, through: :coop_member

  has_many :claim_coverages
  has_many :batch_group_remits
  has_many :group_remits, through: :batch_group_remits
  has_many :batch_health_decs, as: :healthdecable, dependent: :destroy
  has_many :batch_dependents, dependent: :destroy
  has_many :member_dependents, through: :batch_dependents
  has_many :batch_beneficiaries, dependent: :destroy
  has_many :member_dependents, through: :batch_beneficiaries
  has_many :batch_remarks, as: :remarkable, dependent: :destroy
  has_many :reserve_batches, as: :batchable, dependent: :destroy, class_name: "Actuarial::ReserveBatch"
  has_many :adjusted_coverages, as: :coverageable, dependent: :destroy
  has_many :notifications, as: :notifiable
  has_many :coverage_notifications, as: :coverageable, dependent: :destroy


  alias_attribute :health_declaration, :batch_health_decs
  alias_attribute :remarks, :batch_remarks

  #* Class Methods *#
  def self.get_member_gyrt_coverages(member)
    joins(coop_member: :member).where(member: { id: member.id })
  end

  def self.get_reserves(date)
    joins(coop_member: :member).where(expiry_date: date.., insurance_status: :approved)
  end

  def self.get_gyrt_encoded(user_id)
    includes(group_remits: {agreement: :plan}).where(plan: {id: [1,3,4]}).where(group_remits: {mis_user: user_id}).count
  end

  def self.compute_terms(expiry_date, effectivity_date, batch=nil)
    # ! revert the formula to the original formula due to incorrect terms computation
    # ((expiry_date - effectivity_date) / (365/12)).to_f.round
    # (expiry_date.year - effectivity_date.year) * 12 + (expiry_date.month - effectivity_date.month) + ((expiry_date.day - effectivity_date.day) >= 15 ? 1 : 0)
    months = (expiry_date.year - effectivity_date.year) * 12 + (expiry_date.month - effectivity_date.month)
    anniversary_day = [effectivity_date.day, Date.new(expiry_date.year, expiry_date.month, -1).day].min
    month_anniversary = Date.new(expiry_date.year, expiry_date.month, anniversary_day)

    if expiry_date < month_anniversary
      months -= 1
      leftover_days = (expiry_date - (month_anniversary << 1)).to_i
    else
      leftover_days = (expiry_date - month_anniversary).to_i
    end

    if batch.present? && batch.group_remit.agreement.grace_period? # Checking for agreements with grace period like MASCOOP
      months += 1 if leftover_days >= 30
    elsif batch.present? && batch.group_remit.agreement.cooperative.geo_region.branch.territory_id == 1 #LUZON
      months += 1 if leftover_days >= 16
    else
      months += 1 if leftover_days >= 15
    end

    months = ((expiry_date - effectivity_date) / (365.0/12)).round

    months
  end


  def self.process_batch(batch, group_remit, rank = nil, premium = nil)
    agreement = group_remit.agreement
    coop_member = batch.coop_member

    # previous_coverage = agreement.agreements_coop_members.where.not(status: "transferred").find_by(coop_member_id: coop_member.id)
    # transferred_member = agreement.agreements_coop_members.where(status: "transferred").find_by(coop_member_id: coop_member.id)

    previous_coverage = coop_member.batches
                                    .joins(batch_group_remits: :group_remit)
                                    .where(batch_group_remits: { batch: batch })
                                    .where(group_remits: { status: 4 })
                                    .where.not(batches: { status: :denied })
                                    .where.not(batches: { expiry_date: nil })
                                    .where("batches.effectivity_date < ?", batch.effectivity_date)
                                    .order("batches.effectivity_date DESC")
                                    .first
    # transferred_member = coop_member.batches.where(status: "transferred")


    batch.effectivity_date = Date.today if batch.effectivity_date.nil?
    batch.expiry_date = group_remit.expiry_date if batch.expiry_date.nil?
    batch.terms = if batch.effectivity_date.present? && batch.expiry_date.present?
                    self.compute_terms(batch.expiry_date, batch.effectivity_date)
                  elsif batch.effectivity_date.present? && group_remit.expiry_date.present?
                    self.compute_terms(group_remit.expiry_date, group_remit.effectivity_date)
                  else
                    group_remit.terms
                  end

    # Calculate expiry date directly based on effectivity date and terms
    # if batch.effectivity_date.present? && batch.terms.present?
    #   # batch.expiry_date = batch.effectivity_date.advance(months: batch.terms).prev_day
    #   batch.expiry_date = batch.effectivity_date
    # elsif group_remit.effectivity_date.present? && group_remit.terms.present?
    #   # batch.expiry_date = group_remit.effectivity_date.advance(months: group_remit.terms).prev_day
    #   batch.expiry_date = group_remit.effectivity_date
    # else
    #   batch.expiry_date = group_remit.expiry_date unless agreement.anniversary_type.downcase == 'multiple'
    # end


    batch.first_name = coop_member.member.first_name
    batch.middle_name = coop_member.member&.middle_name
    batch.last_name = "#{coop_member.member.last_name}#{coop_member.member.suffix.present? ? " #{coop_member.member.suffix}" : ""}"
    batch.birthdate = coop_member.member.birth_date
    batch.civil_status = coop_member.member.civil_status
    batch.age = batch.member_details.age(batch.effectivity_date)
    check_plan(agreement, batch, rank, group_remit, premium)

    if previous_coverage.present? || group_remit.for_renewal?
      month_difference = expiry_and_today_month_diff(previous_coverage.expiry_date)

      if month_difference > 24
        batch.status = :reinstated
      elsif group_remit.for_renewal? || (previous_coverage.expiry_date.present? && previous_coverage.expiry_date <= Date.today)
        batch.status = :renewal
      else
        batch.status = :recent
      end
    # elsif transferred_member.present?
    #   batch.status = :transferred
    else
      batch.status = :recent
    end

    if group_remit.mis_entry?
      if batch.system_premium > batch.premium
        batch.payment_category = :under_payment
      elsif batch.system_premium < batch.premium
        batch.payment_category = :over_payment
      else
        batch.payment_category = :regular
      end
    end
  end

  def self.check_plan(agreement, batch, rank, group_remit, premium)
    acronym = agreement.plan.acronym

    case acronym
    when "GYRTBR", "GYRTFR", "GYRT", "GYRTF", "SIP", "GBLISS", "YES", "KOOPamilya", 'I-CARD'
      batch.set_premium_and_service_fees(rank.present? ? rank : :principal, group_remit, premium) # Determine premium based on rank and batch
    else
      batch.set_premium_and_service_fees(:principal, group_remit, premium, nil, rank) # GBLISS Plan
    end
  end

  def self.expiry_and_today_month_diff(expiry_date)
    today = Date.today

    month_difference = ((today.year * 12 + today.month) - (expiry_date.year * 12 + expiry_date.month)) + (expiry_date.day > today.day ? 1 : 0)
  end

  def self.get_pending_gyrt(group_remits)
    joins(group_remits: :batch_group_remits).where(batch_group_remits: { group_remit:  group_remits}).where(insurance_status: :pending)
  end

  def self.compute_gross_premium
    # gross_prem = sum(:premium)
    # approved_batches = self.approved
    approved_batches = self.where(insurance_status: [:approved, :reconsidered])

    gross_prem = 0

    approved_batches.each do |batch|
      due = batch.system_premium.to_d > 0 ? batch.system_premium : batch.premium
      gross_prem += (batch.class == LoanInsurance::Batch && batch.adjusted_prem.to_d > 0) ? batch.adjusted_prem.to_d : due.to_d
    end

    unless self.first.instance_of?(LoanInsurance::Batch)
      gross_prem += self.includes(:batch_dependents)
      .sum {|batch| batch.batch_dependents&.approved&.where(invoice_id: nil)&.sum(:premium) }
    end

    gross_prem
  end

  def self.total_premium(status = nil)
    scope = all
    scope = scope.where(status: status) if status.present?
    scope.sum(:premium)
  end

  def self.get_unused_premiums(current_user = nil)
    filtered_batches = if current_user.present? && current_user.is_treasurer?
                          self.approved.where(invoice_id: nil)
                        else
                          all
                        end

                        unused_prem = 0

    filtered_batches.each do |batch|
      next if batch.id.nil?
      chosen_prem = if batch.adjusted_prem.to_d > 0
                      batch.adjusted_prem.to_d
                    elsif batch.system_premium.to_d > 0
                      batch.system_premium.to_d
                    else
                      batch.premium.to_d
                    end

      unused = batch.adjusted_unuse.present? && batch.adjusted_unuse > 0 ? batch.adjusted_unuse : batch.unused

      if unused.to_d > chosen_prem
        unused_prem += chosen_prem.to_d
      else
        unused_prem += unused.to_d
      end
    end

    unused_prem
  end

  def self.compute_coop_commission
    if self.first.is_a?(LoanInsurance::Batch)
      sum {|batch| batch.under_payment? && batch.group_remit.is_old_process? ? batch.send(:calculate_service_fee, batch.rate.coop_sf, batch.system_premium) : batch.adjusted_coop_sf.to_d > 0 ? batch.adjusted_coop_sf.to_d.round(2) : batch.coop_sf_amount.to_d.round(2) }
    else
      batches = self.includes(:batch_dependents)
      batch_sf = batches.sum { |batch| batch.coop_sf_amount.to_d.round(2) }
      batch_dependent_sf = batches.sum { |batch| batch.batch_dependents&.approved&.where(invoice_id: nil)&.sum(:coop_sf_amount).to_d.round(2) }
      batch_sf + batch_dependent_sf
    end
  end

  def self.get_denied_principal_premiums
    self.denied.sum(:premium)
  end

  def self.compute_net_premium
    # approved_batches = self.approved
    approved_batches = self.where(insurance_status: [:approved, :reconsidered])
    net_prem = 0

    approved_batches.each do |batch|
      due = batch.system_premium.to_d > 0 ? batch.system_premium.to_d : batch.premium.to_d

      if batch.class == LoanInsurance::Batch
        if batch.adjusted_premium_due.to_d > 0
          due = batch.adjusted_premium_due.to_d
        else
          due = batch.adjusted_prem.to_d > 0 ? batch.adjusted_prem.to_d : due
          unuse = batch.adjusted_unuse.to_d > 0 ? batch.adjusted_unuse.to_d : batch.unused.to_d

          due = (due - unuse) > 0 ? (due - unuse) : 0
        end
      end

      net_prem += due
    end

    unless self.first.instance_of?(LoanInsurance::Batch)
      net_prem += self.includes(:batch_dependents)
        .sum {|batch| batch.batch_dependents&.approved&.where(invoice_id: nil)&.sum(:premium) }
    end

    net_prem -= self.compute_coop_commission
    net_prem.round(2)
  end

  #* Instance Methods *#

  def get_batch_main_benefit_coverage
    agreement_benefit.product_benefits.find_by(product_benefits: {main: true})&.coverage_amount.to_d
  end

  def full_name
    if last_name.blank? && first_name.blank?
      coop_member.full_name
    else
      "#{self.last_name}, #{self.first_name} #{self.middle_name}"
    end
  end

  def update_valid_health_dec
    self.update_attribute(:valid_health_dec, true)
    self.save!
  end

  def member_details
    coop_member.member
  end

  def get_benefits
    agreement_benefit.product_benefits
  end


  def dependent_ids
    batch_dependents.pluck(:member_dependent_id)
  end


  def beneficiary_ids
    batch_beneficiaries.pluck(:member_dependent_id)
  end


  def dependents_premium
    batch_dependents.sum(:premium)
  end

  def dependents_manual_premium
    batch_dependents.sum(:manual_premium)
  end

  def get_group_remit
    case self.class.name
    when "Batch"
      self.group_remits.find_by(type: "Remittance")
    else
      self.group_remit
    end
  end

  def get_terms
    if terms.present?
      terms
    else
      (self.expiry_date - self.effectivity_date).to_i / 30
    end
  end

  def denied_dependents(user)
    batch_dependents.each do |dep|
      unless dep.denied?
        dep.batch_remarks.build(remark: "Denied due to principal is denied.", remarkable: dep, user: user)
        dep.update!(insurance_status: :denied)
      end
    end
  end

  def self.ransackable_attributes(auth_object = nil)
    ["name", "insurance_status"]
  end

  private

  def accept_insurance
    self.insurance_status = :approved

    if self.previous_effectivity_date.nil? || self.previous_effectivity_date.empty?
      self.status = :recent
    else
      self.status = :renewal
    end
  end

  def check_eff_and_exp_dates
    if effectivity_date.present? && expiry_date.present?
      if effectivity_date > expiry_date || effectivity_date == expiry_date
        errors.add(:effectivity_date, "invalid")
        errors.add(:expiry_date, "invalid")
      end
    end
  end

  def check_expiry_date
    if expiry_date.present? && effectivity_date.present? && expiry_date < effectivity_date
      errors.add(:expiry_date, "should be greater than effectivity date")
    end
  end


end
