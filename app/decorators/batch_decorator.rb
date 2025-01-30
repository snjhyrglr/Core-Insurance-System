class BatchDecorator < Draper::Decorator
  delegate_all

  # Define presentation-specific methods here. Helpers are accessed through
  # `helpers` (aka `h`). You can override attributes, for example:
  #
  #   def created_at
  #     helpers.content_tag :span, class: 'time' do
  #       object.created_at.strftime("%a %m/%d/%y")
  #     end
  #   end

  def status_color
    case object.insurance_status
    when "for_review" then "text-warning"
    when "approved" then "text-success"
    when "pending" then "text-secondary"
    when "denied" then "text-danger"
    when "terminated" then "text-danger"
    end
  end

  def insurance_badge
    # if object.approved? && !object.group_remit.payment_verification?
    if object.approved? && !object&.group_remits&.find_by(type: "Remittance")&.payment_verification?
      "primary"
    elsif object.denied?
      "danger"
    else
      "warning text-dark"
    end
  end

  def status_badge
    if object.recent?
      "primary"
    elsif object.reloan? || object.renewal?
      "warning text-dark"
    else
      "danger"
    end
  end

  def capitalized_insured_type
    object.agreement_benefit
        .name
        .titleize
  end

  def insurance_status_text
    group_remit = batch.instance_of?(LoanInsurance::Batch) ? batch.group_remit : batch.group_remits.find_by(type: "Remittance")

    if group_remit.payment_verification? && batch.approved?
      "For Payment"
    else
      object.insurance_status.titleize
    end
  end

end
