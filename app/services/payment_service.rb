class PaymentService
  def initialize(payment_receipt, current_user)
    @current_user = current_user
    @payment_receipt = payment_receipt
  end

  def post_payment
    ActiveRecord::Base.transaction do
      @payment_receipt.invoices.each do |invoice|
        next if invoice.invoice_request_tracker.nil?
        if invoice.entriable_type == "Cooperative" # if entriable is cooperative, get the group remit from the invoice request tracker
          @group_remit = invoice.invoice_request_tracker.trackable.invoicable.group_remit
        else
          @group_remit = invoice.entriable
        end
        @group_remit.paid!

        if @group_remit.type == "LoanInsurance::GroupRemit"
          @group_remit.update_members_total_loan(invoice)
          @group_remit.update_batch_coverages(invoice)
          @group_remit.terminate_unused_batches(@current_user, invoice)
        else
          @group_remit.update_batch_remit(invoice)
          @group_remit.update_batch_coverages(invoice)
        end

        unless @group_remit.is_old_process?
          @group_remit.cashier_entries << invoice
          @group_remit.process_coverage.update(for_invoice: false)
        end
      end
    end

    "Collection receipt created!"
  end

  def cancel_payment
    ActiveRecord::Base.transaction do
      @payment_receipt.invoices.each do |invoice|
        next if invoice.invoice_request_tracker.nil?

        @group_remit = invoice.entriable
        @group_remit.payment_verification!

        if @group_remit.type == "LoanInsurance::GroupRemit"
          @group_remit.update_members_total_loan(invoice, reverse: true)
          @group_remit.update_batch_coverages(invoice, reverse: true)
          @group_remit.terminate_unused_batches(@current_user, invoice, reverse: true)
        else
          @group_remit.update_batch_remit(invoice, reverse: true)
          @group_remit.update_batch_coverages(invoice, reverse: true)
        end

        unless @group_remit.is_old_process?
          # @group_remit.cashier_entries << invoice
          @group_remit.process_coverage.update(for_invoice: true)
        end
      end
    end
  end
end
