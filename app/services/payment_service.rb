class PaymentService
  def initialize(payment, current_user, entry)
    @payment = payment
    @current_user = current_user
    @entry = entry
  end

  def post_payment
    group_remit = @payment.payable

    ActiveRecord::Base.transaction do
      @payment.approved! if not @payment.for_initialize?
      group_remit.paid! if @payment.approved?
      Notification.create!(notifiable: group_remit.agreement.cooperative, message: "#{group_remit.name} payment verified.")

      if group_remit.type == "LoanInsurance::GroupRemit"
        group_remit.update_members_total_loan
        group_remit.update_batch_coverages
        group_remit.terminate_unused_batches(@current_user)
      else
        group_remit.update_batch_remit
        group_remit.update_batch_coverages
      end

      approved_batches = group_remit.batches.approved.where(invoice_id: nil)
      approved_batches.update_all(invoice_id: @entry.id)
      group_remit.cashier_entries << @entry
      group_remit.process_coverage.update(for_invoice: false)
      @entry.invoice_request_tracker.trackable.invoice_posted!
      @entry.update(post_date: Date.today)
    end

    "Payment posted."
  end
end
