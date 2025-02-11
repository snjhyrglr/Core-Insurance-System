module Treasury::CashierEntryHelper
  def show_commission_rate(invoice)
    invoice.commission_rate > 0 ? number_to_percentage(invoice.commission_rate, precision: 2) : '-'
  end

  def show_commission_breakdown(invoice)
    if invoice.commission_rate > 0
      link_to to_curr(invoice.agent_com), commission_breakdown_treasury_cashier_entry_path(invoice), data: {turbo_frame: 'modal'}
    else
      to_curr(invoice.agent_com)
    end
  end

  def invoices_header_title(status)
    case status
    when "posted"
      "POSTED INVOICES"
    when "pending"
      "PENDING INVOICES"
    when "cancelled"
      "CANCELLED INVOICES"
    when "for_approval"
      "FOR APPROVAL INVOICES"
    else
      "INVOICES"
    end
  end
end
