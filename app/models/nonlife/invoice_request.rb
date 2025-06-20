class Nonlife::InvoiceRequest < LifeInvoiceRequest
  self.table_name = "nonlife_invoice_requests"

  attr_accessor :other_charges

  validates_presence_of :policy_id, :policyholder_name, :policyholder_address, :amount, :net_amount, :vat, :plan,
                        :branch_code, :requestor_name, :policy_number

  scope :for_invoice, -> {
    requested.or(invoice_cancelled)
    .order(created_at: :desc)
  }

  scope :by_branch, -> (branch) {
    where(branch_code: branch.branch_code)
  }

  def to_s
    policyholder_name
  end

  def sanitize_address
    policyholder_address.gsub("<br>", "")
  end

  def other_charges_total
    dst.to_f + lgt.to_f + pt.to_f + ra.to_f + coc_vf.to_f + coc_sys.to_f + coc_oth.to_f + coc_bc.to_f + nf.to_f + sf.to_f + oth.to_f + fst.to_f
  end

  def get_address
    policyholder_address.gsub("<br>", "")
  end
end
