module Treasury::CashierEntryHelper
  def show_commission_rate(invoice)
    invoice.commission_rate > 0 ? number_to_percentage(invoice.commission_rate, precision: 2) : '-'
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

  def within_24_hours?(entry)
    entry.post_date.present? && entry.post_date >= 24.hours.ago
  end
end
