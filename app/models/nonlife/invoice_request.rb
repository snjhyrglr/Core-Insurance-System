class Nonlife::InvoiceRequest < LifeInvoiceRequest
  self.table_name = "nonlife_invoice_requests"

  validates_presence_of :policy_id, :policyholder_name, :policyholder_address, :amount, :net_amount, :vat, :plan,
                        :branch_code, :requestor_name, :policy_number

  def sanitize_address
    policyholder_address.gsub("<br>", "")
  end
end
