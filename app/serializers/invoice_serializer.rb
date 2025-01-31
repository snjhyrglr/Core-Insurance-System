class InvoiceSerializer
  def initialize(invoice)
    @invoice = invoice
  end

  def as_json
    {
      id: @invoice.id,
      invoice_no: @invoice.or_no,
      invoice_date: @invoice.or_date,
      policy_id: @invoice.entriable.policy_id,
      request_id: @invoice.entriable_id,
      account_id: @invoice.treasury_account_id,
      total_prem: @invoice.amount,
      basic_prem: @invoice.deposit,
      vat: @invoice.vat,
      created_at: @invoice.created_at,
      updated_at: @invoice.updated_at,
      creator: @invoice.employee,
      status: @invoice.status,
      branch: @invoice.branch.branch_code,
      particulars: @invoice.particulars,
      post_date: @invoice.post_date,
      cancelled_date: @invoice.cancelled_date,
      check: @invoice.check,
      cash: @invoice.cash
    }
  end
end
