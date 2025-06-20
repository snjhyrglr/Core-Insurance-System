class PaymentReceiptSerializer
  def initialize(payment_receipt)
    @payment_receipt = payment_receipt
  end

  def as_json
    {
      id: @payment_receipt.id || '',
      receipt_no: @payment_receipt.receipt_no || '',
      receipt_date: @payment_receipt.receipt_date || '',
      amount: @payment_receipt.amount || '',
      particulars: @payment_receipt.particulars || '',
      deposit_date: @payment_receipt.deposit_date || '',
      payor: @payment_receipt.payor || '',
      cash: @payment_receipt.cash || '',
      check: @payment_receipt.check || '',
      vatable: @payment_receipt.vatable || false,
      status: @payment_receipt.status || '',
      created_at: @payment_receipt.created_at || '',
      updated_at: @payment_receipt.updated_at || '',
      branch: @payment_receipt.branch&.branch_code || '',
      creator: @payment_receipt.creator&.get_fullname || '',
      editor: @payment_receipt.editor&.get_fullname || '',
      invoices: format_invoices
    }
  end

  private

  def format_invoices
    @payment_receipt.invoices.map do |invoice|
      {
        id: invoice.id,
        invoice_no: invoice.or_no || '',
        policy_no: invoice.policy_number || '',
      }
    end
  end
end
