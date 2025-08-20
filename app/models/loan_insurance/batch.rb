class LoanInsurance::Batch < Batch
  self.table_name = "loan_insurance_batches"

  attr_accessor :encoded_premium, :encoded_unused, :coop_bank, :full_payment_date, :particulars
  include CoverageStatus

  # after_save :pfrs_contract_save
  before_destroy :remove_unused_loan

  validate :agreement_benefit, unless: :skip_validation # skip agreement_benefit validation
  validates_presence_of :coop_member_id, :insurance_status, :loan_amount, :effectivity_date, :expiry_date

  belongs_to :group_remit, class_name: "LoanInsurance::GroupRemit", foreign_key: "group_remit_id", optional: true
  has_one :agreement, through: :group_remit
  belongs_to :loan, class_name: "LoanInsurance::Loan", foreign_key: "loan_insurance_loan_id", optional: true
  belongs_to :rate, class_name: "LoanInsurance::Rate", foreign_key: "loan_insurance_rate_id", optional: true
  # has_one :pfrs_coverage, class_name: "Pfrs::Coverage"
  has_one :pfrs_coverage, as: :batchable, class_name: "Pfrs::Coverage"
  has_one :pfrs_insurance_contract, as: :contractable, class_name: "Pfrs::InsuranceContract"

  belongs_to :invoice, class_name: "Treasury::CashierEntry", optional: true

  has_many :details, class_name: "LoanInsurance::Detail"
  has_many :batch_health_decs, as: :healthdecable, dependent: :destroy
  has_many :batch_remarks, as: :remarkable, dependent: :destroy
  has_many :reinsurance_batches
  has_many :reinsurance_members, through: :reinsurance_batches
  has_many :reinsurer_ri_batches, through: :reinsurance_batches
  has_many :reserve_batches, class_name: "Actuarial::ReserveBatch", as: :batchable, dependent: :destroy
  has_many :reserves, through: :reserve_batches, class_name: "Actuarial::Reserve"
  has_many :adjusted_coverages, as: :coverageable, dependent: :destroy
  has_many :coverage_notifications, as: :coverageable, dependent: :destroy
  has_many :voucher_requests, as: :requestable, dependent: :destroy, class_name: 'Accounting::VoucherRequest'


  #* Class Methods *#
  def self.recompute(batches, current_user=nil)

    # Agreement ID = 873 is special case for DIVISORIA TRADERS DEVELOPMENT COOPERATIVE that computes premium by days not by terms
    agreement = batches.first.group_remit.agreement
    ctr = 0
    batches.each do |batch|
      # prem = batch.group_remit.is_old_process? ? batch.premium : batch.system_premium
      if batch.send(:find_loan_rate, agreement, batch).is_a?(LoanInsurance::Rate)
        if batch.rate.nil?
          batch.rate = batch.send(:find_loan_rate, agreement)
        end
      else
        rem = batch.send(:find_loan_rate, agreement).to_s
          batch.pending! if ["for_review", "pending"].include?(batch.insurance_status)
          batch.batch_remarks.create!(remark: rem, user: current_user.userable, status: :pending)
        next
      end

      batch.terms = Batch.compute_terms(batch.expiry_date, batch.effectivity_date, batch)

      if batch.group_remit.agreement.id == 873
        batch.compute_premium(batch.premium, batch.group_remit.agreement)
      elsif batch.group_remit.mis_entry?
        batch.compute_premium(batch.premium, batch.group_remit.agreement)
      else
        batch.compute_premium(nil, batch.group_remit.agreement)
      end

      # prem = batch.group_remit.is_old_process? ? batch.premium : batch.system_premium
      batch.premium_due = batch.premium.to_f - batch.unused.to_f

      if batch.premium_due < 0
        batch.excess = batch.premium_due.abs
        batch.premium_due = 0
      end

      prem = if batch.group_remit.is_old_process?
               batch.premium
             elsif batch.adjusted_premium_due > 0
               batch.adjusted_premium_due
             else
               batch.premium_due
             end
      if Cooperative::NET_UNUSED.include?(batch.group_remit.cooperative.id)
        prem = batch.premium_due
      end

      if batch.rate.riders.present?
        rider_prem = batch.get_total_rider_prem
        batch.coop_sf_amount = batch.send(:calculate_service_fee, batch.rate.coop_sf, prem - rider_prem)
      else
        batch.coop_sf_amount = batch.send(:calculate_service_fee, batch.rate.coop_sf, prem)
      end
      # batch.coop_sf_amount =  ApplicationController.helpers.count_decimal(coop_comm) > 0 ? coop_comm.truncate(3) : coop_comm

      if batch.group_remit.agreement.comm_type == "Net Commission"
        premium = batch.group_remit.is_old_process? ? batch.premium : batch.premium_due
        batch.agent_sf_amount = batch.send(:calculate_service_fee,batch.rate.agent_sf, premium - batch.coop_sf_amount)
      else
        batch.agent_sf_amount = batch.send(:calculate_service_fee,batch.rate.agent_sf, premium)
      end

      ctr += 1 if batch.save!
    end
    return ctr
  end

  # Implemented self.total_premium in Batch class *#
  # def self.total_premium
  #   prem = 0
  #   paid_coverages.each do |batch|
  #     prem += batch.adjusted_premium_due > 0 ? batch.adjusted_premium_due : batch.premium
  #   end

  #   prem
  # end

  def self.total_premium(status = nil)
    scope = all
    scope = scope.where(status: status) if status.present?
    prem = 0

    scope.each do |batch|
      chosen_prem = batch.adjusted_prem.to_d > 0 ? batch.adjusted_prem.to_d : batch.system_premium.to_d
      prem += chosen_prem.round(2)
    end

    prem
  end

  def self.total_coop_sf
    coop_sf = 0
    paid_coverages.each do |batch|
      coop_sf += batch.adjusted_coop_sf > 0 ? batch.adjusted_coop_sf : batch.coop_sf_amount
    end

    coop_sf
  end

  def self.total_net
    total_premium - total_coop_sf
  end

  def self.get_member_lppi_coverages(member)
    joins(coop_member: :member).where(member: { id: member.id })
  end

  def self.get_reserves(start_date = nil, end_date)
    reserve_date = end_date.end_of_year
    joins(coop_member: :member).where.not(insurance_status: :denied).where(created_loan_amount: 500.., expiry_date: reserve_date..)
  end

  def self.get_lppi_batches_count(user_id)
    includes(group_remit: { agreement: :plan }).where(plan: { id: 2 }).where(group_remit: { mis_user: user_id }).count
  end

  def self.get_ri_batches(ri_period)
    where(effectivity_date: ri_period, loan_amount: 350000.., insurance_status: :approved)
  end

  def self.get_reserve_batches(date)
    joins(coop_member: :member).where(expiry_date: date.., insurance_status: :approved)
  end

  def self.get_pending_lppi(group_remits)
    where(group_remit: group_remits).where(insurance_status: :pending)
  end

  def self.get_long_term_loan(group_remits)
    where(group_remit: group_remits).where.not(date_mature: nil, date_release: nil).select { |batch| batch.call_for_private_meth("terms", nil, nil, nil, batch.date_mature, batch.date_release) >= 60 }
  end

  def self.corrected_batches
    includes(:batch_remarks).where(batch_remarks: { status: :corrected }).pluck(:remarkable_id)
  end

  def self.get_for_corrected_batches(corrected_batches)
    includes(:batch_remarks).where(batch_remarks: { status: :mis_correction }).where.not(batch_remarks: { remarkable_id: corrected_batches })
  end

  def self.batches_with_md_remarks(current_user, md)
    includes(:batch_remarks).includes(group_remit: :process_coverage).where(process_coverages: { team: [current_user.userable.teams] }, substandard: true, for_md: true).where(batch_remarks: { user: md.userable }).count > 0
  end

  def self.batches_for_md_review(current_user)
    includes(group_remit: :process_coverage).where(process_coverages: { team: [current_user.userable.teams] }, substandard: true, for_md: true)
  end

  def self.add_remarks(batch_ids, type, current_user)
    ctr = 0

    where(id: batch_ids).each do |batch|
      if type == "under"
        up_amount = batch.system_premium - batch.premium
        batch.batch_remarks.create!(remark: "This batch has underpayment of #{up_amount}", user: current_user.userable, status: :pending)
        batch.update!(insurance_status: :pending)
        ctr += 1
      elsif type == "over"
        op_amount = batch.premium - batch.system_premium
        batch.batch_remarks.create!(remark: "This batch has overpayment of #{op_amount}", user: current_user.userable, status: :pending)
        batch.update!(insurance_status: :pending)
        ctr += 1
      end
    end

    return ctr
  end

  def self.ransackable_attributes(auth_object = nil)
    super + ['insurance_status']
  end

  #* SII Methods *#

  def sii_skip_validation
    group_remit.agreement.plan.acronym == "SII"
  end

  def sii_process_batch(encoded_premium = nil, current_user = nil, encoded_unused = nil)
    agreement = group_remit.agreement
    sii_set_terms_and_details(agreement)
    loan_rate = find_loan_rate(agreement)
    previous_coverage = agreement.agreements_coop_members.where.not(status: "transferred").find_by(coop_member_id: coop_member.id)
    transferred_member = agreement.agreements_coop_members.where(status: "transferred").find_by(coop_member_id: coop_member.id)

    if previous_coverage.present?
      month_difference = expiry_and_today_month_diff(previous_coverage.expiry)

      if month_difference > 24
        self.status = :reinstated
      else
        self.status = :reloan
      end
    elsif transferred_member.present?
      self.status = :transferred
    else
      self.status = :recent
    end

    if self.loan_amount <= agreement.nel
      self.valid_health_dec = true
    end

    # self.premium = (loan_amount / 1000) * ((loan_rate.annual_rate / 12) * terms)
    # self.unused = 0
    # self.premium_due = premium
    # self.coop_sf_amount = calculate_service_fee(loan_rate.coop_sf, premium_due)

    # if self.group_remit.agreement.comm_type == "Net Commission"
    #   self.agent_sf_amount = calculate_service_fee(loan_rate.agent_sf, premium_due - self.coop_sf_amount)
    # else
    #   self.agent_sf_amount = calculate_service_fee(loan_rate.agent_sf, premium_due)
    # end

    if self.rate.nil?
      if group_remit.mis_entry? && group_remit.is_old_process?
        self.premium = encoded_premium.to_f
        self.unused = encoded_unused.to_f
        self.premium_due = premium - unused
        self.system_premium = self.premium
        self.coop_sf_amount = 0
        self.agent_sf_amount = 0
      end

      loan_rate
      # calculate_values(agreement, loan_rate, encoded_premium, encoded_unused, current_user)
    else
      calculate_values(agreement, loan_rate, encoded_premium, encoded_unused, current_user)
      true
    end
  end

  def sii_set_terms_and_details(agreement)
    # self.effectivity_date = Date.today
    # anniv_date = agreement.anniversaries.present? ? agreement.anniversaries.first.anniversary_date : effectivity_date.next_year
    # self.expiry_date = self.effectivity_date <= anniv_date ? anniv_date : anniv_date.next_year
    self.terms = Batch.compute_terms(expiry_date, effectivity_date)
    self.insurance_status = :encoded unless self.insurance_status == :pending
    self.age = coop_member.age(effectivity_date)
    self.first_name = coop_member.member.first_name
    self.middle_name = coop_member.member&.middle_name
    self.last_name = coop_member.member.last_name
    self.birthdate = coop_member.member.birth_date
    self.civil_status = coop_member.member.civil_status
    self.loan = coop_member.cooperative.loans.find_by(for_sii: true)
  end

  #* Instance Methods *#

  def process_batch(encoded_premium = nil, current_user = nil, encoded_unused = nil, for_import=nil)
    return :no_dates if effectivity_date.nil? || expiry_date.nil?

    agreement = group_remit.agreement
    set_terms_and_details
    loan_rate = find_loan_rate(agreement)

    # previous_coverage = agreement.agreements_coop_members
    #                       .where.not(status: "transferred")
    #                       .where(coop_member_id: coop_member.id)
    #                       .order(effectivity: :desc)
    #                       .first
    
    previous_coverage = self.coop_member
                            .loan_batches
                            .approved
                            .joins(:group_remit)
                            .where(group_remit: {status: :paid})
                            .order(effectivity_date: :desc)
                            .first

    transferred_member = self.coop_member
                            .loan_batches
                            .approved
                            .transferred
                            .joins(:group_remit)
                            .where(group_remit: {status: :paid})
                            .order(effectivity_date: :desc)
                            .first

    if previous_coverage.present?
      month_difference = expiry_and_today_month_diff(previous_coverage.expiry_date)

      if month_difference > 24
        self.status = :reinstated
      else
        self.status = :renewal
      end
    elsif transferred_member.present?
      self.status = :transferred
    else
      self.status = :recent
    end

    # requires no health declaration if loan amount is less than or equal to agreement's nel
    # if self.loan_amount <= agreement.nel
    if self.rate.nil?
      self.valid_health_dec = false
    else
      if self.loan_amount.to_f <= self.rate.nel.to_f
        self.valid_health_dec = true
      else
        cm = coop_member
        prev_cov = coop_member.loan_batches.order(effectivity_date: :desc).last

        self.valid_health_dec = prev_cov.present? ? prev_cov.valid_health_dec : false
      end
    end

    # if effectivity_date < Date.today
    unless group_remit.or_date.nil?
      if effectivity_date < group_remit.or_date
        if ((group_remit.or_date - effectivity_date).to_i / 30) >= 2 #months
          self.batch_remarks.build(remark: "The remittance is late by over 60 days as of today.",
                                   status: :pending,
                                   user: current_user.userable)
          self.insurance_status = :pending
        end
      end
    end

    #! do not add code after this validation as this is the return value of the method
    #! please add them above this comment
    if self.rate.nil?
      if group_remit.mis_entry? && group_remit.is_old_process?
        self.premium = encoded_premium.to_f
        self.unused = encoded_unused.to_f
        self.premium_due = premium - unused
        self.system_premium = self.premium
        self.coop_sf_amount = 0
        self.agent_sf_amount = 0
      end

      loan_rate
      # calculate_values(agreement, loan_rate, encoded_premium, encoded_unused, current_user)
    else
      calculate_values(agreement, loan_rate, encoded_premium, encoded_unused, current_user)
      true
    end
  end

  def get_terms
    terms
  end

  def get_rate_age_range
    (self.rate.min_age..self.rate.max_age).include?(self.age)
  end

  def update_prem_substandard(sub_rate)
    self.adjusted_prem = (self.loan_amount / 1000) * (sub_rate * self.terms)
  end

  def add_adjustment(rate, current_user, type=nil)

    total_rate = self.rate.annual_rate * rate
    adjusted_coverage = (self.premium) / (total_rate / 12 * self.terms) * 1000
    adjusted_premium = (self.loan_amount / 1000) * ((total_rate / 12) * self.terms)
    underpayment = adjusted_premium - self.premium

    adjusted_coverages.build(
      substandard_rate: rate,
      total_rate: total_rate,
      adjusted_premium: adjusted_premium,
      adjusted_coverage: adjusted_coverage,
      underpayment: underpayment,
      status: :pending,
    )
    if group_remit.mis_entry == true && group_remit.is_old_process?
      if type == true
        self.adjusted_prem = adjusted_premium
        self.adjusted_coop_sf = adjusted_premium * (self.rate.coop_sf / 100)
        self.adjusted_agent_sf = adjusted_premium * (self.rate.agent_sf / 100)
        self.adjusted_premium_due = adjusted_premium - adjusted_unuse.to_f
      else
        self.adjusted_cov = adjusted_coverage
      end
    end

    self.substandard = true
    self.insurance_status = :pending
    batch_remarks.build(remark: "Adjusted Premium and Coverage set.", status: :prem_adjust, user: current_user.userable)
  end

  def adjustment(type, current_user, adjusted)
    case type
    when "accept"
      self.adjusted_prem = adjusted.adjusted_premium
      # if unused_loan_id && unused_loan_id <> 0
      #   previous_batch = LoanInsurance::Batch.find(unused_loan_id)
      #   previous_batch.update(status: :terminated, terminate_date: self.effectivity_date)
      #   unused_term = compute_terms(previous_batch.expiry_date, effectivity_date)
      #   self.adjusted_unuse = (previous_batch.loan_amount / 1000) * (rate.monthly_rate * unused_term)
      #   self.adjusted_premium_due = self.adjusted_prem - adjusted_unuse
      # elsif unused_loan_id == 0

      # else
      #   self.adjusted_unuse = 0
      #   self.adjusted_premium_due = self.adjusted_prem
      # end
      self.adjusted_unuse = unused
      abs_prem = self.adjusted_prem - self.adjusted_unuse

      self.adjusted_premium_due = if abs_prem < 0
                                    0
                                  else
                                    abs_prem
                                  end

      self.excess = if abs_prem < 0
                      abs_prem.abs
                    else
                      0
                    end

      self.adjusted_coop_sf = calculate_service_fee(self.rate.coop_sf, self.adjusted_premium_due, self.unused)

      if self.group_remit.agreement.comm_type == "Net Commission"
        self.adjusted_agent_sf = calculate_service_fee(self.rate.agent_sf, self.adjusted_premium_due - self.adjusted_coop_sf)
      else
        self.adjusted_agent_sf = calculate_service_fee(self.rate.agent_sf, self.adjusted_premium_due)
      end

      self.payment_category = :regular


      batch_remarks.build(remark: "Adjusted premium accepted. : #{self.adjusted_prem}", status: :prem_adjust, user: current_user.userable)
    when "asis"
      self.adjusted_cov = adjusted.adjusted_coverage
      batch_remarks.build(remark: "Adjusted coverage accepted. : #{self.adjusted_cov}", status: :cov_adjust, user: current_user.userable)
    end

    adjusted.update!(status: :approved)
  end

  def check_md_reco
    self.batch_remarks.where(status: 2).count
  end

  def compute_unused_premium(full_payment_date)
    unused_term = compute_terms(expiry_date, full_payment_date.to_date)
    (loan_amount / 1000) * (rate.monthly_rate * unused_term)
  end


  def underpayment_amount
    if adjusted_premium_due > 0
      adjusted_premium_due - system_premium
    else
      system_premium - premium
    end
  end

  def get_ri_date(ri)
    self.reinsurance_batches.find_by(reinsurance: ri, batch: self).ri_date
  end

  def get_ri_eff_exp(ri, type)
    if type == "eff"
      self.reinsurance_batches.joins(:reinsurance_member).find_by(reinsurance_member: { reinsurance: ri }, batch: self).ri_effectivity
    elsif type == "exp"
      self.reinsurance_batches.joins(:reinsurance_member).find_by(reinsurance_member: { reinsurance: ri }, batch: self).ri_expiry
    elsif type == "terms"
      self.reinsurance_batches.joins(:reinsurance_member).find_by(reinsurance_member: { reinsurance: ri }, batch: self).ri_terms
    end
  end

  def get_ri_batch_id(ri)
    self.reinsurance_batches.joins(:reinsurance_member).find_by(reinsurance_member: { reinsurance: ri }, batch: self).id
  end

  def batch_dependents
    nil
  end

  def calculate_values(agreement, loan_rate, encoded_premium = nil, encoded_unused = nil, current_user = nil)
    compute_premium(encoded_premium, agreement, current_user)
    self.excess = 0 # reset excess value

    if encoded_unused # and encoded_unused > 0
      self.unused = encoded_unused

      if unused_loan_id and unused_loan_id != 0
        update_prev_batch_and_return_unused_term(unused_loan_id, true)
      else
        self.batch_remarks.find_or_initialize_by(remark: "Unused loan not found. Manual review required.", user: current_user)
      end
    else
      if unused_loan_id and unused_loan_id != 0
        update_prev_batch_and_return_unused_term(unused_loan_id)
      else
        self.unused = 0
      end
    end

    # self.premium_due = (premium.to_f + grace_period_prem.to_f) - unused.to_f
    self.premium_due = premium.to_f - unused.to_f

    if self.premium_due < 0
      self.excess = self.premium_due.abs
      self.premium_due = 0
    end

    # if adjusted prem is present and not 0, use it, otherwise use the original premium
    prem = self.adjusted_prem.present? && self.adjusted_prem != 0 ? self.adjusted_prem : self.premium
    if self.adjusted_unuse.present? && self.adjusted_unuse > prem
      self.excess = (self.adjusted_unuse - prem).abs
    end

    # if agreement.with_markup == true
    #   self.coop_sf_amount = calculate_service_fee((loan_rate.coop_sf + loan_rate.markup_sf.to_s.to_d), premium_due)
    # else
    #   if loan_rate == 0
    #     self.coop_sf_amount = 0
    #   else
    #     self.coop_sf_amount = calculate_service_fee(loan_rate.coop_sf, premium_due)
    #   end
    # end

    if loan_rate == 0
      self.coop_sf_amount = 0
    else
      if loan_rate.riders.present?
        rider_prem = get_total_rider_prem
        self.coop_sf_amount = calculate_service_fee(loan_rate.coop_sf, premium_due - rider_prem)
      else
        self.coop_sf_amount = calculate_service_fee(loan_rate.coop_sf, premium_due)
      end
    end

    self.agent_sf_amount = case loan_rate
      when 0 then 0
      else
        if self.group_remit.agreement.comm_type == "Net Commission"
          calculate_service_fee(loan_rate.agent_sf, premium_due - self.coop_sf_amount)
        else
          self.agent_sf_amount = calculate_service_fee(loan_rate.agent_sf, premium_due)
        end
      end
  end

  def compute_premium(encoded_premium, agreement, current_user = nil)

    # Agreement ID = 873 is special case for DIVISORIA TRADERS DEVELOPMENT COOPERATIVE that computes premium by days not by terms

    if [873, 1188].include?(agreement.id)
    # if agreement.id == 873
      days = (expiry_date - effectivity_date).to_i
      self.system_premium = (loan_amount / 1000.0) * ((rate.annual_rate / 365.0) * days)
      self.premium = self.system_premium
      self.premium_due = self.premium
      return
    end


    if encoded_premium.present? && encoded_premium > 0
      self.premium = encoded_premium

      #! commented due to davao concern markup will not be used in CIS computation
      # if agreement.with_markup?
      #   rate_with_markup = (rate.annual_rate.to_s.to_d / 12) + (rate.markup_rate.to_s.to_d)
      #   self.system_premium = (loan_amount / 1000) * (rate_with_markup * terms)
      # else
      #   if self.rate.nil?
      #     self.system_premium = 0
      #   else
      #     if agreement.grace_period?
      #       self.system_premium = (loan_amount / 1000) * ((rate.annual_rate / 12) * terms) + (loan_amount / 1000) * (rate.grace_period_rate)
      #     else
      #       self.system_premium = (loan_amount / 1000) * ((rate.annual_rate / 12) * terms)
      #     end
      #   end
      # end

      if self.rate.nil?
        self.system_premium = 0
      else
        if agreement.grace_period?
          self.grace_period_prem = (loan_amount / 1000) * ((rate.annual_rate / 12) / 2)
          # self.system_premium = ((loan_amount / 1000) * ((rate.annual_rate / 12) * terms)) + ((rate.annual_rate / 12) / 2)
        # else
          # self.system_premium = (loan_amount / 1000) * ((rate.annual_rate / 12) * terms)
          # else
          #   self.system_premium = (loan_amount / 1000) * ((rate.annual_rate / 12) * terms)
        end

        self.system_premium = (loan_amount / 1000) * ((rate.annual_rate / 12) * terms) + self.grace_period_prem
      end

      # if agreement.grace_period?
      #   self.grace_period_prem = (loan_amount / 1000) * (rate.grace_period_rate)
      #   self.system_premium += self.grace_period_prem
      # end

      # if self.group_remit.mis_entry?
      #   # prem = group_remit.agreement.with_markup? && !encoded_premium.present? ? with_mark_up_premium : system_premium
      #   prem = encoded_premium.present? ? encoded_premium : system_premium

      #   if self.system_premium.present? && self.system_premium != self.premium
      #     if prem > (self.premium + self.grace_period_prem)
      #       self.payment_category = :under_payment
      #       self.batch_remarks.build(remark: "System: Underpayment", user: current_user)
      #     elsif prem < (self.premium + self.grace_period_prem)
      #       self.payment_category = :over_payment
      #       self.batch_remarks.build(remark: "System: Overpayment", user: current_user)
      #     end
      #   else
      #     self.payment_category = :regular
      #   end
      # end
    else
      if rate.present?
        #! commented due to davao concern markup will not be used in CIS computation
        # if agreement.with_markup?
        #   rate_with_markup = (rate.annual_rate / 12) + (rate.markup_rate)
        #   self.premium = (loan_amount / 1000) * (rate_with_markup * terms) # use encoded premium by MIS if present
        # else
        #   self.premium = (loan_amount / 1000) * ((rate.annual_rate / 12) * terms) # use encoded premium by MIS if present
        # end

        # self.premium = (loan_amount / 1000) * ((rate.annual_rate / 12) * terms) # use encoded premium by MIS if present
        # self.system_premium = self.premium

        if agreement.grace_period?
          self.grace_period_prem = (loan_amount / 1000) * ((rate.annual_rate / 12) / 2)
          # self.system_premium = ((loan_amount / 1000) * ((rate.annual_rate / 12) * terms)) + ((rate.annual_rate / 12) / 2)
          # self.system_premium = (loan_amount / 1000) * ((rate.annual_rate / 12) * terms) + (loan_amount / 1000) * (rate.grace_period_rate)
          # self.system_premium = (loan_amount / 1000) * ((rate.annual_rate / 12) * terms)
        end

        if rate.riders.present?
          rider_prem = get_total_rider_prem
        else
          rider_prem = 0
        end

        self.system_premium = (loan_amount / 1000) * ((rate.annual_rate / 12) * terms) + self.grace_period_prem.to_d + rider_prem

        # self.system_premium = (loan_amount / 1000) * ((rate.annual_rate / 12) * terms) + rider_prem
        self.premium = self.system_premium
      else
        # if no birthdate and no premium encoded
        self.system_premium = 0
        self.premium = 0
      end
    end

    if self.group_remit.mis_entry? && self.group_remit.is_old_process?
      # prem = group_remit.agreement.with_markup? && !encoded_premium.present? ? with_mark_up_premium : system_premium
      if self.system_premium.present? && self.system_premium.round(2) != self.premium.round(2)
        if system_premium.round(2) > (self.premium.round(2))
          self.payment_category = :under_payment
          self.batch_remarks.build(remark: "System: Underpayment", user: current_user)
        elsif system_premium.round(2) < (self.premium.round(2))
          self.payment_category = :over_payment
          self.batch_remarks.build(remark: "System: Overpayment", user: current_user)
        end
      else
        self.payment_category = :regular
      end
    end
  end

  def get_total_rider_prem
    prem = 0
    if rate.riders.present?
      rate.riders.each do |rider|
        prem += self.send(:calculate_rider_prem, rider.annual_prem_rate, loan_amount, terms)
        # self.send(:calculate_service_fee, batch.rate.coop_sf, batch.premium_due)
      end
    end
    return prem
  end

  def update_prev_batch_and_return_unused_term(unused_loan_id, system_unused = false)
    previous_batch = LoanInsurance::Batch.find(unused_loan_id)
    previous_batch.update(status: :terminated, terminate_date: effectivity_date)
    unused_term = Batch.compute_terms(previous_batch.expiry_date, effectivity_date)
    coop_id = previous_batch.group_remit.cooperative.id
    # binding.pry if previous_batch.last_name == 'VILLARAZA'
    if Cooperative::NET_UNUSED.include?(coop_id)
      if previous_batch.present?
        previous_batch.coop_sf_amount = self.rate.present? ? previous_batch.premium * (self.rate.coop_sf / 100) : 0
        previous_batch.premium_due = previous_batch.premium - previous_batch.coop_sf_amount
      end
    end
    prev_prem = Cooperative::NET_UNUSED.include?(coop_id) ? previous_batch.premium_due : previous_batch.premium

    if system_unused
      if previous_batch.rate.present?
        self.system_unused = (previous_batch.loan_amount / 1000) * (previous_batch.rate.monthly_rate * unused_term)
        self.system_unused = (self.system_unused - (self.system_unused * (self.rate.coop_sf / 100))) if Cooperative::NET_UNUSED.include?(coop_id)
      else
        self.system_unused = (((prev_prem) / previous_batch.terms ) * unused_term)
      end

      self.unused = self.system_unused
    else
      if previous_batch.rate.present?
        self.unused = (previous_batch.loan_amount / 1000) * (previous_batch.rate.monthly_rate * unused_term)
        self.unused = (self.unused - (self.unused * (self.rate.coop_sf / 100))) if Cooperative::NET_UNUSED.include?(coop_id)
      else
        self.unused = (((prev_prem) / previous_batch.terms ) * unused_term)
      end
    end
  end

  def previous_loan
    unless unused_loan_id.nil? or unused_loan_id == 0
      LoanInsurance::Batch.find(unused_loan_id)
    end
  end

  # def with_mark_up_premium
  #   if group_remit.agreement.with_markup?
  #     rate_with_markup = (rate.annual_rate / 12) + (rate.markup_rate)
  #     self.premium = (loan_amount / 1000) * (rate_with_markup * terms) # use encoded premium by MIS if present
  #   end
  # end

  def call_for_private_meth(type, agreement, percentage, premium, date1 = nil, date2 = nil)
    case type
    when "rate"
      find_loan_rate(agreement)
    when "sf"
      calculate_service_fee(percentage, premium)
    when "terms"
      Batch.compute_terms(date1, date2)
    end
  end

  def get_or_number
    approved_payments = self.group_remit.payments.approved
    group_remit.official_receipt.present? ? group_remit.official_receipt : approved_payments.first.nil? ? "-" : approved_payments.first.entries.first&.or_no
  end

  def get_or_date
    approved_payments = self.group_remit.payments.approved
    group_remit.or_date.present? ? group_remit.or_date : approved_payments.first.nil? ? "-" : approved_payments.first.entries.first&.or_date
  end

  def remove_unused_loan
    if self.unused_loan_id.present? && self.unused_loan_id != 0
      unused_loan = LoanInsurance::Batch.find(self.unused_loan_id)
      unused_loan.update!(status: :recent, terminate_date: nil)
    end
  end

  def remarks_correction(type)
    case type
    when "for_correction"
      batch_remarks.where(status: :mis_correction)
    when "corrected"
      batch_remarks.where(status: :corrected)
    end
  end

  def get_under_over_payment
    if adjusted_premium_due.to_f > 0
       system_premium - adjusted_premium_due.to_f
    else
      system_premium - premium
    end
  end

  def net_premium
    (premium_due.to_s.to_f + grace_period_prem.to_s.to_f) - coop_sf_amount.to_s.to_f
  end

  def pfrs_coverage_save
    end_date = expiry_date.next_month.beginning_of_month - 1
    start_date = Date.today
    duration_in_months = (end_date.year * 12 + end_date.month) - (start_date.year * 12 + start_date.month)
    pfrs_type = duration_in_months > 12 ? 0 : 1
    # raise "error"
    begin
      pfrs_group = Pfrs::IfrsGroup.find_by(end_date: end_date, group_type: pfrs_type)
      if pfrs_group.nil?
        pfrs_group = Pfrs::IfrsGroup.create!(group_type: pfrs_type, end_date: end_date)
      end
      coverage = self.pfrs_coverage
      if coverage.nil?
        coverage = Pfrs::Coverage.create!(batchable: self, pfrs_group: pfrs_group, start_date: start_date, end_date: end_date, premium: self.premium, monthly_rate: self.premium/12, service_fee: self.coop_sf_amount, sf_monthly: self.coop_sf_amount/12, pfrs_type: pfrs_type)
      else
        coverage.update!(pfrs_group: pfrs_group, start_date: start_date, end_date: end_date, premium: self.premium, monthly_rate: self.premium/12, service_fee: self.coop_sf_amount, sf_monthly: self.coop_sf_amount/12, pfrs_type: pfrs_type)
      end
    rescue ActiveRecord::RecordInvalid => e
      Rails.logger.error "Pfrs::IfrsGroup creation failed: #{e.record.errors.full_messages.join(", ")}"
      raise
    end
  end

  def pfrs_contract_save
    ## comment due to TOT error
    # end_date = self.expiry_date.next_month.beginning_of_month - 1
    # start_date = Date.today
    # duration_in_months = (end_date.year * 12 + end_date.month) - (start_date.year * 12 + start_date.month)

    # begin
    #   insurance_contact = self.pfrs_insurance_contract
    #   if insurance_contact.nil?
    #     insurance_contract = Pfrs::InsuranceContract.create!(contractable: self, start_date: start_date, end_date: end_date, term: duration_in_months, total_premium: self.premium, coop_sf: self.coop_sf_amount, agent_sf: self.agent_sf_amount)
    #   else
    #     insurance_contract.update!(start_date: start_date, end_date: end_date, term: duration_in_months, total_premium: self.premium, coop_sf: self.coop_sf_amount, agent_sf: self.agent_sf_amount)
    #   end
    # rescue ActiveRecord::RecordInvalid => e
    #   Rails.logger.error "Pfrs::IfrsGroup creation failed: #{e.record.errors.full_messages.join(", ")}"
    #   raise
    # end
  end

  def lppi_premium_paid #
    if group_remit.is_old_process?
      # return group_remit.agreement.grace_period? ? lppi_net_prem + grace_period_prem : lppi_net_prem
      # return group_remit.agreement.grace_period? ? premium + grace_period_prem : premium
      # premium_due
      premium
    else
      receipt = invoice&.payment_receipts&.posted

      if receipt.present?
        # premium_due
        self.lppi_net_prem
      else
        0
        # return group_remit.agreement.grace_period? ? premium + grace_period_prem : premium
      end
    end
  end

  def lppi_premium_due
    # prem = group_remit.is_old_process? ? premium : system_premium
    prem = group_remit.is_old_process?  ? premium : system_premium
    return adjusted_prem.to_d > 0 ? adjusted_prem : prem
  end

  def lppi_coverage
    adjusted_cov.to_d > 0 ? adjusted_cov : loan_amount
    # if adjusted_cov > 0 && adjusted_coverages.where(status: :approved).count >= 1
    #   adjusted_cov
    # else
    #   loan_amount
    # end
  end

  def lppi_coop_sf
    adjusted_coop_sf.to_f > 0 ? adjusted_coop_sf.to_f : coop_sf_amount
    # if adjusted_coop_sf > 0 && adjusted_coverages.where(status: :approved).count >= 1
    #   adjusted_coop_sf
    # else
    #   coop_sf_amount
    # end
  end

  def lppi_net_prem
    batch_prem = group_remit.is_old_process? ? premium : system_premium
    prem = adjusted_prem.to_d > 0 ? adjusted_prem : batch_prem
    coop_sf = adjusted_coop_sf.to_d > 0 ? adjusted_coop_sf : coop_sf_amount.to_f

    unuse = adjusted_unuse.to_d > 0 ? adjusted_unuse : self.unused.to_f
    # unuse = (unuse.to_d - excess.to_d) < 0 ? 0 : (unuse.to_d - excess.to_d)
    net = prem - coop_sf - unuse
    net < 0 ? 0 : net
  end


  def check_fme(current_user)
    total_loan_amount = coop_member.member.total_loan_amount.to_d + loan_amount

    batch_remarks.create!(remark: "Member is subject For Medical Exam. Total Loan Amount: #{total_loan_amount}.", user: current_user.userable, status: :fme) if total_loan_amount >= 5000000
  end

  private

  def skip_validation
    true
  end\

  def set_terms_and_details
    self.terms = Batch.compute_terms(expiry_date, effectivity_date, self)
    self.insurance_status = :encoded unless self.insurance_status == :pending
    self.age = coop_member.age(effectivity_date)
    self.first_name = coop_member.member.first_name
    self.middle_name = coop_member.member&.middle_name
    self.last_name = coop_member.member.last_name
    self.birthdate = coop_member.member.birth_date
    self.civil_status = coop_member.member.civil_status
    self.date_release = effectivity_date if not self.date_release.present?
    self.date_mature = expiry_date if not self.date_mature.present?
  end

  def find_loan_rate(agreement, batch=nil)
    # self.rate = agreement.loan_rates.where("min_age <= ? AND max_age >= ?", age, age).where("? BETWEEN min_amount AND max_amount", loan_amount).first
    if batch.present? && batch.rate.present?
      return batch.rate
    else
      date_checker = Date.parse("0001-01-01")
      age_loan_rate = agreement.loan_rates.where("min_age <= ? AND max_age >= ? AND active = ?", age, age, true)
  
      if age_loan_rate.empty?
        if coop_member.member.birth_date == date_checker
          self.system_premium = 0 #to accept blank birth_dates for MIS entries
          return 0
        else
          return :no_rate_for_age
        end
      else
        self.rate = age_loan_rate.where("? BETWEEN min_amount AND max_amount", loan_amount).first
  
        if self.rate.nil?
          return :no_rate_for_amount
        else
          return self.rate
        end
      end
    end
  end

  def calculate_rider_prem(rider_rate, loan_amount, terms)
    month_rate = rider_rate.to_f / 12
    (loan_amount / 1000) * (month_rate) * terms
  end

  def calculate_service_fee(service_fee_percentage, premium, unused=nil)
    if unused.nil?
      (service_fee_percentage / 100.to_d) * premium
    else
      (service_fee_percentage / 100.to_d) * (premium - unused)
    end
  end

  def compute_terms(expiry_date, effectivity_date)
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

    months += 1 if leftover_days > 15
    months
  end

  def expiry_and_today_month_diff(expiry_date)
    today = Date.today

    month_difference = ((today.year * 12 + today.month) - (expiry_date.year * 12 + expiry_date.month)) + (expiry_date.day > today.day ? 1 : 0)
    # month_difference = ((today - effectivity_date) / 30).to_f.round
  end
end
