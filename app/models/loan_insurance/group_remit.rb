class LoanInsurance::GroupRemit < GroupRemit
  before_destroy :remove_unused_batches
  validates :type, inclusion: { in: ["LoanInsurance::GroupRemit"], message: "is not valid" }

  has_many :batches, class_name: "LoanInsurance::Batch", foreign_key: "group_remit_id", dependent: :destroy
  # has_many :payments, as: :payable, dependent: :destroy, class_name: "Payment"


  def terminate_unused_batches(current_user)
    unused_ids = batches.pluck(:unused_loan_id).compact
    unused_batches = LoanInsurance::Batch.where(id: unused_ids).includes(coop_member: :member)
    # unused_batches.update_all(insurance_status: :terminated)
    unused_batches.each do |batch|
      member = batch.coop_member.member
      member.update!(total_loan_amount: member.total_loan_amount - batch.loan_amount)
      member.update!(for_reinsurance: false) if member.total_loan_amount < 550_000

      batch.update!(terminate_date: Date.today)
      batch.remarks.create(remark: "Insurance terminated, tagged as unused by system on #{Date.today.strftime("%B %d, %Y")}", user: current_user, remarkable: batch, status: :terminated,
batch_status: "terminated")
    end
  end

  # def set_total_premiums_and_fees
  #   # self.gross_premium = approved_premium_due
  #   # self.coop_commission = approved_coop_commissions
  #   # self.agent_commission = approved_agent_commissions
  #   # self.net_premium = approved_premium_due - approved_coop_commissions - approved_agent_commissions

  #     if self.process_coverage.status == "approved"
  #       if self.mis_entry?
  #         self.status = :paid
  #         # self.update_batch_remit
  #         self.update_batch_coverages

  #         # net_prem = initial_gross_premium - (denied_principal_premiums + denied_dependent_premiums)
  #         if denied_premiums > 0
  #           self.refund_amount = denied_premiums
  #           # self.refund_amount = (self.gross_premium - approved_premiums) - ((self.gross_premium - approved_premiums) * (agreement.coop_sf / 100))
  #         end

  #       else
  #         self.status = :for_payment
  #         # Notification.create(notifiable: self.agreement.cooperative, message: "#{self.name} is approved and now for payment.")
  #         Notification.create(notifiable: self.agreement.cooperative, message: "#{self.name} is approved and now for payment.", process_coverage: self.process_coverage)
  #       end
  #     else
  #       self.status.nil? ? "under_review" : self.status
  #     end
  #     # self.status = :for_payment
  #     # Notification.create(notifiable: self.agreement.cooperative, message: "#{self.name} is approved and now for payment.")
  #   end

  #   self.save!
  # end

  # def compute_net_premium
  #   compute_gross_premium - compute_coop_commission
  # end

  def approved_agent_commissions
    batches.approved.sum(:agent_sf_amount)
  end

  def approved_coop_commissions
    batches.approved.sum(:coop_sf_amount)
  end

  def approved_premium_due
    batches.approved.sum(:premium_due)
  end

  # def coop_net_premium
  #   approved_premium_due - approved_coop_commissions
  # end

  def get_unused_premiums
    batches.sum(:unused)
  end

  # def total_gross_premium
  #   batches.sum(:premium)
  # end

  def total_excess_premium
    batches.sum(:excess)
  end

  def total_coop_comm
    batches.sum(:coop_sf_amount)
  end

  def total_under_payment
    batches.where(payment_category: :under_payment).sum(:premium)
  end

  def total_up_sf
    batches.where(payment_category: :under_payment).sum(:coop_sf_amount)
  end

  def total_up_less_sf
    total_under_payment - total_up_sf
  end

  # def total_loan_amount
  #   batches.sum(:loan_amount)
  # end

  def total_premium_due
    batches.sum(:premium_due)
  end

  def payments
    Payment.where(payable_type: "LoanInsurance::GroupRemit", payable_id: self.id)
  end

  def update_members_total_loan
    batches = self.batches.approved.includes(coop_member: :member)

    batches.each do |batch|
      member = batch.coop_member.member

      member.update!(total_loan_amount: member.total_loan_amount + batch.loan_amount)
      member.update!(for_reinsurance: true) if member.total_loan_amount >= 550_000
    end
  end

  def batches_with_incorrect_prem
    batches.where("premium != system_premium OR unused != system_unused")
  end

  def remove_unused_batches
    batches.each do |batch|
      if batch.unused_loan_id.present?
        batch.remove_unused_loan
      end
    end
  end

  def total_loan_amount(type)
    case type
    when "all"
      batches.sum(:loan_amount)
    when "approved"
      batches.where(insurance_status: :approved).sum(:loan_amount)
    when "denied"
      batches.where(insurance_status: :denied).sum(:loan_amount)
    when "pending"
      batches.where(insurance_status: :pending).sum(:loan_amount)
    when "over"
      batches.where(payment_category: :over_payment).sum(:loan_amount)
    when "under"
      batches.where(payment_category: :under_payment).sum(:loan_amount)
    end
  end

  def total_premium_paid(type)
    case type
    when "all"
      batches.sum(:premium)
    when "approved"
      batches.where(insurance_status: :approved).sum(:premium)
    when "denied"
      batches.where(insurance_status: :denied).sum(:premium)
    when "pending"
      batches.where(insurance_status: :pending).sum(:premium)
    when "over"
      batches.where(payment_category: :over_payment).sum(:premium)
    when "under"
      batches.where(payment_category: :under_payment).sum(:premium)
    end
  end

  def total_premium_due(type)
    case type
    when "all"
      batches.sum(:premium_due)
    when "approved"
      batches.where(insurance_status: :approved).sum(:premium_due)
    when "denied"
      batches.where(insurance_status: :denied).sum(:premium_due)
    when "pending"
      batches.where(insurance_status: :pending).sum(:premium_due)
    when "over"
      batches.where(payment_category: :pending).sum(:premium_due)
    when "under"
      batches.where(payment_category: :under).sum(:premium_due)
    end
  end

  def total_coop_comm(type)
    case type
    when "all"
      batches.sum(:coop_sf_amount)
    when "approved"
      batches.where(insurance_status: :approved).sum(:coop_sf_amount)
    when "denied"
      batches.where(insurance_status: :denied).sum(:coop_sf_amount)
    when "pending"
      batches.where(insurance_status: :pending).sum(:coop_sf_amount)
    when "over"
      batches.where(payment_category: :pending).sum(:coop_sf_amount)
    when "under"
      batches.where(payment_category: :under).sum(:coop_sf_amount)
    end
  end

  def total_net_premium(type)
    case type
    when "all"
      batches.map(&:net_premium).sum
    when "approved"
      batches.where(insurance_status: :approved).map(&:net_premium).sum
    when "denied"
      batches.where(insurance_status: :denied).map(&:net_premium).sum
    when "pending"
      batches.where(insurance_status: :pending).map(&:net_premium).sum
    when "over"
      batches.where(payment_category: :pending).map(&:net_premium).sum
    when "under"
      batches.where(payment_category: :under).map(&:net_premium).sum
    end
  end

  def get_for_nmls
    batches.joins(:coop_member).select do |batch|
      batch.coop_member.check_5m_coverages
    end.map(&:id)
  end

  def get_filtered_batches(type=nil)
    case type
    when "under"
      batches.where(payment_category: :under_payment)
    when "over"
      batches.where(payment_category: :over_payment)
    when "no_bday"
      batches.where(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
    when "under_age"
      batches.where(age: ..agreement.get_rate_min_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
    when "over_age"
      batches.where(age: agreement.get_rate_max_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
    else
      batches
    end
  end


  #  moved to parent class group_remit.rb
  # def with_deficiency?
  #   batches.where(payment_category: :under_payment)
  #     .or(batches.where(payment_category: :over_payment))
  #     .or(batches.where(birthdate: Batch::DEFAULT_DATE_NO_BDAY))
  #     .or(batches.where(age: ..agreement.get_rate_min_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY))
  #     .or(batches.where(age: agreement.get_rate_max_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY))
  #     .present?
  # end
end
