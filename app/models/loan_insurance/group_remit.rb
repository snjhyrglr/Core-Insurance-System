class LoanInsurance::GroupRemit < GroupRemit
  # before_destroy :remove_unused_batches

  validates :type, inclusion: { in: ["LoanInsurance::GroupRemit"], message: "is not valid" }

  has_many :batches, class_name: "LoanInsurance::Batch", foreign_key: "group_remit_id", dependent: :destroy

  def terminate_unused_batches(current_user, invoice, reverse: false)
    unused_ids = invoice.loan_batches.pluck(:unused_loan_id).compact
    unused_batches = LoanInsurance::Batch.where(id: unused_ids).includes(coop_member: :member)
    # unused_batches.update_all(insurance_status: :terminated)
    unused_batches.each do |batch|
      member = batch.coop_member.member

      if reverse
        member.update!(total_loan_amount: member.total_loan_amount + batch.loan_amount)
        member.update!(for_reinsurance: true) if member.total_loan_amount >= 550_000

        batch.update!(terminate_date: nil)
        batch.remarks.where(status: :terminated).destroy_all
      else
        member.update!(total_loan_amount: member.total_loan_amount - batch.loan_amount)
        member.update!(for_reinsurance: false) if member.total_loan_amount < 550_000

        batch.update!(terminate_date: Date.today)
        batch.remarks.create(
          remark: "Insurance terminated, tagged as unused by system on #{Date.today.strftime("%B %d, %Y")}",
          user: current_user,
          remarkable: batch,
          status: :terminated,
          batch_status: "terminated"
        )
      end
    end
  end

  def compute_net_premium(user = nil)
    net = compute_gross_premium(user) - compute_coop_commission(user) - compute_denied_premium

    # if self.paid? || self.for_payment?
    #   net -= approved_unused_premium_total
    # else
    #   net -= unused_premium_total
    # end

    net -= unused_premium_total
  end

  # def approved_unused_premium_total
  #   batches.approved.sum(:unused) - batches.approved.sum(:excess)
  # end

  def unused_premium_total
    if self.payment_verification? || self.paid? || self.for_payment?
      batches.approved.sum(:unused) - batches.approved.sum(:excess)
    else
      batches.sum(:unused) - batches.sum(:excess)
    end
  end

  def approved_agent_commissions
    batches.approved.sum(:agent_sf_amount)
  end

  def approved_coop_commissions
    batches.approved.sum(:coop_sf_amount)
  end

  def approved_premium_due
    batches.approved.sum(:premium_due)
  end

  def get_unused_premiums(current_user = nil, status: nil)
    batches = status.present? ? self.batches.where(insurance_status: status) : self.batches

    if current_user.present? && current_user.is_treasurer?
      # batches.approved.where(invoice_id: nil).sum(:unused) - batches.approved.where(invoice_id: nil).sum(:excess)
      batches.approved.where(invoice_id: nil).sum(:unused)
    else
      batches.sum(:unused)
    end
  end

  def unused_premium_without_ors
    for_invoice_batches = batches.where(invoice_id: nil)
    approved_batches = for_invoice_batches.approved.or(for_invoice_batches.reconsidered)

    if self.instance_of?(LoanInsurance::GroupRemit)
      unused = approved_batches.sum(:unused) - approved_batches.sum(:excess)
      unused < 0 ? 0 : unused
    else
      0.0
    end
  end

  def total_excess_premium
    batches.sum(:excess)
  end

  def total_under_payment
    total_up = 0
    batches.each do |b|
      if b.under_payment?
        total_up += b.system_premium - b.premium
      else
        total_up += b.adjusted_coverages.first.underpayment if b.adjusted_coverages.present?
      end
    end
    return total_up
    # batches.where(payment_category: :under_payment).sum(:system_premium) - batches.where(payment_category: :under_payment).sum(:premium)# + AdjustedCoverage.where(coverageable: batches).sum(:underpayment)
  end

  def total_up_sf
    batches.where(payment_category: :under_payment).sum(:coop_sf_amount)
  end

  def total_up_less_sf
    total_under_payment - total_up_sf
  end

  def payments
    Payment.where(payable_type: "LoanInsurance::GroupRemit", payable_id: self.id)
  end

  def update_members_total_loan(invoice, reverse: false)
    invoiced_batches = invoice.loan_batches.includes(coop_member: :member)

    invoiced_batches.each do |batch|
      member = batch.coop_member.member

      if reverse
        member.update!(total_loan_amount: member.total_loan_amount - batch.loan_amount)
        member.update!(for_reinsurance: false) if member.total_loan_amount < 550_000
      else
        member.update!(total_loan_amount: member.total_loan_amount + batch.loan_amount)
        member.update!(for_reinsurance: true) if member.total_loan_amount >= 550_000
      end
    end
  end

  def batches_with_incorrect_prem
    batches.where("premium + grace_period_prem != system_premium OR unused != system_unused")
           .where("system_premium > 0")
  end

  # def remove_unused_batches
  #   batches.each do |batch|
  #     if batch.unused_loan_id.present?
  #       batch.remove_unused_loan
  #     end
  #   end
  # end

  def save_coop_remit
    group_remit = GroupRemit.find(params[:id])
    coop_branch_id = current_user.userable.coop_branch.id

    coop_input = CoopInputStatus.new(
      group_remit_id: group_remit.id,  # pass id, not object
      coop_branch_id: coop_branch_id,
      status: 1
    )

    if coop_input.save
      redirect_to group_remit_path(group_remit), notice: "Input saved successfully. (Status: #{coop_input.status})"
    else
      error_messages = coop_input.errors.full_messages.join(", ")
      redirect_to group_remit_path(group_remit), alert: "Failed to save input status: #{error_messages}"
    end
  end


  def should_render_buttons_for?(user)
    return true unless user.is_coop_user?

    coop_branch_id = user.userable.try(:coop_branch)&.id
    coop_id = user.userable.try(:cooperative_id)

    input_status = CoopInputStatus.where(
                    group_remit_id: id,
                    coop_branch_id: coop_branch_id,
                    cooperative_id: coop_id
                  ).order(created_at: :desc).first

    !input_status&.saved?
  end


  def get_for_nmls
    batches.joins(:coop_member).select do |batch|
      batch.coop_member.check_5m_coverages
    end.map(&:id)
  end

  # def get_filtered_batches(type=nil)
  #   case type
  #   when "under"
  #     batches.where(payment_category: :under_payment)
  #   when "over"
  #     batches.where(payment_category: :over_payment)
  #   when "no_bday"
  #     batches.where(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
  #   when "under_age"
  #     batches.where(age: ..agreement.get_rate_min_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
  #   when "over_age"
  #     batches.where(age: agreement.get_rate_max_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
  #   when "denied"
  #     batches.where(insurance_status: :denied)
  #   when "reconsider"
  #     batches.where(insurance_status: :reconsidered)
  #   when "fme"
  #     batches.select { |batch| batch.coop_member.check_5m_coverages }
  #   else
  #     batches
  #   end
  # end

  def get_invoice
    if mis_entry?
      official_receipt
    else
      approved_payments = payments.approved
      approved_payments.first.nil? ? "N/A" : approved_payments.first.entries.first&.or_no
    end
  end

  def get_invoice_date
    if mis_entry?
      or_date
    else
      approved_payments = payments.approved
      approved_payments.first.nil? ? "N/A" : approved_payments.first.entries.first&.or_date
    end
  end

  def denied_coop_sf
    batches.denied.sum(:coop_sf_amount)
  end

  def under_paid_coop_sf
    batches.under_payment.sum(:coop_sf_amount)
  end

end
