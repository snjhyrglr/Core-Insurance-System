module RemittanceHelper
  def unsubmitted_remittance?(group_remit)
    (group_remit.pending? || group_remit.for_renewal?) && group_remit.instance_of?(Remittance)
  end

  def batch_status_report(status)
    case status
    when "recent" then "NEW"
    when "renewal" then "RENEWAL"
    when "transferred" then "TRANSFERRED"
    when "reinstated" then "REINSTATEMENT"
    end
  end
  
end
