module StatusHelper
  def badge_color(record)
    css = "badge bg-"
    case record.status
    when "requested", "pending"
      css += "warning text-dark"
    when "invoice_issued"
      css += "info"
    when "approved", "invoice_posted"
      css += "success"
    when "cancelled", "invoice_cancelled"
      css += "danger"
    end

    css
  end

  def text_color(record)
    case record.status
    when "requested", "pending"
        "text-warning"
    when "invoice_issued"
      "text-info"
    when "approved", "invoice_posted"
      "text-success"
    when "cancelled", "invoice_cancelled"
      "text-danger"
    end
  end

  def border_color(record)
    css = "border-"
    case record.status
    when "requested", "pending"
      css += "warning"
    when "invoice_issued"
      css += "info"
    when "approved", "invoice_posted"
      css += "success"
    when "cancelled", "invoice_cancelled"
      css += "danger"
    end

    css
  end

  def bg_color(record)
    css = "bg-"
    case record.status
    when "requested", "pending"
      css += "warning"
    when "invoice_issued"
      css += "info"
    when "approved", "invoice_posted"
      css += "success"
    when "cancelled", "invoice_cancelled"
      css += "danger"
    end

    css
  end
end
