class InvoiceSerializer
  def initialize(invoice)
    @invoice = invoice

  end

  def as_json
    entriable = @invoice.entriable

    {
      id: @invoice.id || "",
      invoice_no: @invoice.or_no || "",
      invoice_date: @invoice.or_date || "",
      policy_id: entriable.respond_to?(:policy_id) ? (entriable.policy_id || "") : "",
      policy_no: @invoice.policy_number.to_s || "",
      request_id: @invoice.entriable_id || "",
      total_prem: @invoice.amount || "",
      basic_prem: @invoice.deposit || "",
      vat: @invoice.vat || "",
      created_at: @invoice.created_at || "",
      updated_at: @invoice.updated_at || "",
      creator: @invoice.employee || "",
      status: @invoice.status || "",
      branch: @invoice.branch&.branch_code || "",
      amount_paid: @invoice.amount || "",
      service_fee: @invoice.service_fee || "",
      amount_deposit: @invoice.deposit || "",
      payment_due: @invoice.deposit || "",
      particulars: @invoice.particulars || "",
      post_date: @invoice.post_date || "",
      cancelled_date: @invoice.cancelled_date || "",
      cashier_name: @invoice.employee&.get_fullname || ""
    }
  end
end
