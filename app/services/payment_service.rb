class PaymentService
  def initialize(entry, current_user, group_remit: nil)
    @group_remit = group_remit || entry.entriable
    @current_user = current_user
    @entry = entry
  end

  def post_payment
    ActiveRecord::Base.transaction do
      # @payment.approved! if not @payment.for_initialize?
      @group_remit.paid!

      if @group_remit.type == "LoanInsurance::GroupRemit"
        @group_remit.update_members_total_loan
        @group_remit.update_batch_coverages
        @group_remit.terminate_unused_batches(@current_user)
      else
        @group_remit.update_batch_remit
        @group_remit.update_batch_coverages
      end

      unless @group_remit.is_old_process?
        approved_batches = @group_remit.batches.approved.where(invoice_id: nil)
        Notification.create!(notifiable: @group_remit.agreement.cooperative, message: "#{@group_remit.name} collection receipt issued.")
        approved_batches.update_all(invoice_id: @entry.id)
        @group_remit.cashier_entries << @entry
        @group_remit.process_coverage.update(for_invoice: false)
        @entry.invoice_request_tracker.trackable.invoice_posted!
      end
    end

    "Collection receipt created!"
  end
end
