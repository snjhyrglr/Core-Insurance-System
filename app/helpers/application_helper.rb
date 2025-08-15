module ApplicationHelper
  include Pagy::Frontend

  def to_number(amount)
    number_with_delimiter(amount)
  end
  def to_currency(amount)
    number_to_currency(amount, locale: :ph)
  end

  def psheet_currency(amount)
    number_with_delimiter(number_with_precision(amount, precision: 2), delimiter: ",")
    # number_with_delimiter(amount, precision: 2)
  end

  def to_curr(amount)
    number_to_currency(amount, unit: "")
  end

  def to_longdate(date)
    date&.strftime("%B %d, %Y")
  end

  def to_shortdate(date)
    # date&.strftime("%b %d, %Y")
    date.present? ? date.strftime("%b %d, %Y") : "N/A"
  end
  def start_month(val)
    val.beginning_of_month
  end

  def end_month(val)
    val.end_of_month
  end

  def start_week(val)
    val.beginning_of_week
  end

  def end_week(val)
    val.end_of_week
  end

  def num_delimit(num)
    number_with_delimiter(num)
  end

  def to_percent(num)
    number_to_percentage(num, precision: 1)
  end

  def contestable_age(min, max)
    min == 0 && max == 0 ? "" : "(#{min} to #{max} years old)"
  end

  def extract_from_substring(original_string, substring)
    index = original_string.index(substring)
    index ? original_string[index..-1] : nil
  end

  def contestable_period(period, type)
    period <= 0 ? "Waived Contestability" : "#{pluralize(sprintf('%g', period), type)}"
  end

  def nel_nml(amount = nil)
    amount == 0 ? "None" : "#{to_currency(amount)}"
  end

  def plan_bg(id)
    case id
      when 1 then "bg-primary px-2" # LPPI
      when 2 then "bg-warning px-2" # GYRT
      when 3 then "bg-success px-2" # YES
      when 4 then "bg-danger px-2" # SII
      when 5 then "bg-info px-2" # GBLISS
    end
  end

  def health_dec_answer(id, val, type)
    # if (1..2).include?(id)
    if id == true && type == "HealthDec"
      case val
        when "true" then content_tag(:small, "Yes", class: "text-success")
        when "false" then content_tag(:small, "No", class: "text-danger")
      end
    else
      case val
        when "true" then content_tag(:small, "Yes", class: "text-danger")
        when "false" then content_tag(:small, "No", class: "text-success")
      end
    end
  end

  def insurance_status(val)
    case val
      when "for_review" then content_tag(:span, "For Review", class: "lead text-muted")
      when "pending" then content_tag(:span, "Pending", class: "lead text-dark")
      when "approved" then content_tag(:span, "Approved", class: "lead text-success")
      when "denied" then content_tag(:span, "Denied", class: "lead text-danger")
      when "for_reconsideration" then content_tag(:span, "For Reconsideration", class: "lead text-primary")
      when "md_recom" then content_tag(:span, "Pending", class: "lead text-warning")
    end
  end

  def batch_status(val)
    case val
      when "recent", "approved" then content_tag(:span, val == "recent" ? "NEW" : val.humanize.upcase, class: "badge bg-primary")
      when "transferred" then content_tag(:span, "TRANSFERRED", class: "badge bg-secondary")
      when "renewal", "migrated" then content_tag(:span, val.humanize.upcase, class: "badge bg-success")
      when "reinstated", "pending", "reloan", "for_review", "encoded", "with_discrepancy", "reconsidered" then content_tag(:span, val.humanize.upcase, class: "badge bg-warning text-dark")
      when "for_reconsideration" then content_tag(:span, "FOR RECONSIDER", class: "badge bg-info")
      when "terminated", "denied", "expired" then content_tag(:span, val.humanize.upcase, class: "badge bg-danger")
    end
  end

  def process_dates(type, val)
    content_tag :small do
      "#{type}: #{content_tag(:b, val)}".html_safe
    end
  end

  def process_premiums(type, val)
    # content_tag :span, class: "badge text-dark"  do
    # 	"#{type}: #{content_tag(:b, to_currency(val))}".html_safe
    # end
    content_tag :span, "#{type}: #{to_currency(val)}", class: "badge text-dark text-start"
  end

  def process_premiums_class(val)
    if val == "Net Prem"
      "badge text-success text-start"
    elsif val == "Premium"
      "badge text-dark text-start"
    else
      "badge text-danger text-start"
    end
  end

  def group_remit_status(val)
    case val
      when "pending" then content_tag(:span, "Pending", class: "text-secondary")
      when "under_review" then content_tag(:span, "Under Review", class: "text-secondary")
      when "for_payment" then content_tag(:span, "For Payment", class: "text-secondary")
      when "payment_verification" then content_tag(:span, "Payment Verification", class: "text-secondary")
      when "paid" then content_tag(:span, "Paid", class: "text-secondary")
      when "for_renewal" then content_tag(:span, "For Renewal", class: "text-secondary")
      when "expired" then content_tag(:span, "Expired", class: "text-secondary")
      when "with_pending_members" then content_tag(:span, "With Pending Members", class: "text-secondary")
      when "with_substandard_members" then content_tag(:span, "With Substandard Members", class: "text-secondary")
      when "reupload_payment" then content_tag(:span, "Reupload Payment", class: "text-secondary")
    end
  end

  def process_status(val)
    case val
      when "pending" then content_tag(:span, "Pending", class: "text-secondary")
      when "approved" then content_tag(:span, "Approved", class: "text-success")
      when "denied" then content_tag(:span, "Denied", class: "text-danger")
      when "for_process" then content_tag(:span, "For Process", class: "text-dark")
      when "for_head_approval" then content_tag(:span, "For Head Approval", class: "text-secondary")
      when "for_vp_approval" then content_tag(:span, "For VP Approval", class: "text-secondary")
      when "reprocess" then content_tag(:span, "Reprocessed", class: "text-success")
      when "reprocess_request" then content_tag(:span, "Request for Reprocess", class: "text-secondary")
      when "reprocess_approved" then content_tag(:span, "Request for Reprocess Approved", class: "text-warning")
      when "reconsiderations_processed" then content_tag(:span, "Reconsiderations Processed", class: "text-warning")
      when "reassess" then content_tag(:span, "For Re-assessment", class: "text-primary")
    end
  end

  def remarks_status(val)
    case val
      when "pending" then content_tag(:span, "Pending", class: "badge rounded-pill bg-secondary")
      when "approved" then content_tag(:span, "Approved", class: "badge rounded-pill bg-success")
      when "denied" then content_tag(:span, "Denied", class: "badge rounded-pill bg-danger")
      when "reassess" then content_tag(:span, "For Re-assessment", class: "badge rounded-pill bg-primary")
      when "for_head_approval" then content_tag(:span, "For Head Approval", class: "badge rounded-pill bg-secondary")
      when "for_vp_approval" then content_tag(:span, "For VP Approval", class: "badge rounded-pill bg-secondary")
      when "reprocess" then content_tag(:span, "Reprocessed", class: "badge rounded-pill bg-warning")
      when "reprocess_request" then content_tag(:span, "For Reprocess Request", class: "badge rounded-pill bg-warning")
      when "reprocess_approved" then content_tag(:span, "Reprocess Request Approved", class: "badge rounded-pill bg-success")
      when "rejected" then content_tag(:span, "Rejected", class: "badge rounded-pill bg-danger")
    end
  end

  def insured_type(val, name)
    case val
      when 1 then content_tag(:span, name, class: "badge rounded-pill bg-primary")
      when 2, 3, 4, 5 then content_tag(:span, name, class: "badge rounded-pill bg-info")
      when 6 then content_tag(:span, name, class: "badge rounded-pill bg-success")
      when 7 then content_tag(:span, name, class: "badge rounded-pill bg-success")
      when 8 then content_tag(:span, name, class: "badge rounded-pill bg-warning")
      when 9 then content_tag(:span, name, class: "badge rounded-pill bg-danger")
    end
  end

  def batch_rem_status(val)
    case val
      when "pending" then content_tag(:span, "Pending", class: "badge rounded-pill bg-secondary")
      when "denied" then content_tag(:span, "Denied", class: "badge rounded-pill bg-danger")
      when "md_reco" then content_tag(:span, "M.D Recommendation", class: "badge rounded-pill bg-warning")
      when "request" then content_tag(:span, "Requesting for reconsideration", class: "badge rounded-pill bg-warning text-dark")
      when "terminated" then content_tag(:span, "Terminated", class: "badge rounded-pill bg-danger")
      when "mis_correction" then content_tag(:span, "For Correction", class: "badge rounded-pill bg-warning")

    end
  end

  def formatted_plan_total(plan_name, targets)
    total_amount = targets.joins(:plan).where("plans.name = ?", plan_name).sum(:amount)

    total_amount.positive? ? number_to_currency(total_amount, unit: "₱", precision: 2, delimiter: ",") : "No Available Data Yet"
  end

  def formatted_premium(plan_name, lppi_total_premium, gyrt_total_premium, sii_total_premium, gbliss_total_premium, sip_total_premium, koopamilya_total_premium, yes_total_premium)
    case plan_name
    when "LOAN PAYMENT PROTECTION INSURANCE"
      number_to_currency(lppi_total_premium, unit: "₱", precision: 2, delimiter: ",")
    when "GROUP YEARLY RENEWABLE TERM"
      number_to_currency(gyrt_total_premium, unit: "₱", precision: 2, delimiter: ",")
    when "SAVINGS INCENTIVE INSURANCE"
      number_to_currency(sii_total_premium, unit: "₱", precision: 2, delimiter: ",")
    when "GROUP BASIC LIFE INSURANCE SECURITY SYSTEM"
      number_to_currency(gbliss_total_premium, unit: "₱", precision: 2, delimiter: ",")
    when "STUDENT INSURANCE PLAN"
      number_to_currency(sip_total_premium, unit: "₱", precision: 2, delimiter: ",")
    when "KOOPAMILYA"
      number_to_currency(koopamilya_total_premium, unit: "₱", precision: 2, delimiter: ",")
    when "YOUTH ELDERLY SHIELD"
      number_to_currency(yes_total_premium, unit: "₱", precision: 2, delimiter: ",")
    else
      "No Available Data Yet"
    end
  end


  def aria_sel(index)
    if index == 0 then
      "true"
    else
      "false"
    end

  end

  def approved_status(val)
    if val == true
      content_tag(:p, "ACTIVE", class: "badge rounded-pill bg-success mb-0 float-end")
    else
      content_tag(:p, "INACTIVE", class: "badge rounded-pill bg-danger mb-0 float-end")
    end
  end

  def badge_pill(val)
    case val
      when true then content_tag :span, "ACTIVE", class: "badge rounded-pill bg-success"
      when false then content_tag :span, "INACTIVE", class: "badge rounded-pill bg-danger"
    end
  end

  def coop_user?(current_user)
    current_user.userable_type == "CoopUser"
  end

  def mis_user?(current_user)
    current_user.userable_type == "Employee" && current_user.userable.department_id == 15
  end

  def agent_user?(current_user)
    current_user.userable_type == "Agent"
  end

  def nav_header(current_user)
    user_type = current_user.userable_type

    if user_type == "CoopUser"
      current_user.userable.coop_branch.name
    elsif user_type == "Employee"

      case current_user.userable.department_id
      when 15 then "MANAGEMENT INFORMATION SYSTEM"
      when 11 then "ACCOUNTING"
      when 27 then "AUDIT"
      when 26 then "TREASURY"
      when 30 then "COSO LUZON"
      when 31 then "COSO VISAYAS"
      when 32 then "COSO MINDANAO"
      end

    end
  end

  def coop_with_moa(value)
    case value
    when true
      content_tag(:span, "w/ Agreement", class: "badge rounded-pill bg-success")
    else
      content_tag(:span, "w/o Agreement", class: "badge rounded-pill bg-danger")
    end
  end

  def table_sm_hoverable
    'table table-bordered table-hover bg-white table-sm sm-secondary-text'
  end

  def centered_cell
    'text-center align-middle'
  end

  def view_ors_title(val, mis_user_id)
    case val
    when "enc"
      "#{mis_user_id ? 'My ' : '' }Encoded Invoices"
    when "nt"
      "Untransmitted Invoices"
    when "ne"
      "Invoices for Encoding"
    end
  end

  def environment_header(url)
    case url
    when 'localhost'
      content_tag(:div, 'DEVELOPMENT VERSION', class: 'alert alert-danger text-center')
    when 'demo.cis.1cisp.coop'
      content_tag(:div, 'YOU ARE CURRENTLY USING DEMO VERSION', class: 'alert alert-warning text-center')
    when 'beta.1cisp.coop'
      content_tag(:div, 'YOU ARE CURRENTLY USING BETA VERSION', class: 'alert alert-warning text-center')
    end
  end

  def modal_btn(btn_name, target_name, css)
    content_tag :button, "<i class='bi bi-upload'></i>&nbsp;#{btn_name}".html_safe,
    class: css,
    data: {bs_toggle: "modal",
    bs_target: "##{target_name}"}
  end

  def small_strong_p(title, data)
    "<p><small><strong>#{title}:</strong> <span>#{data}</span></small></p>".html_safe
  end

  def container_check(current_user)
    if params[:controller] == "process_coverages" && params[:action] == "show"
      "container-fluid"
    elsif params[:controller] == "accounting/disbursements" && params[:action] == "index" || "accounting/disbursements" && params[:action] == "test_data" 
      "container-fluid"
    else
      "container"
    end
  end
  


  def user_rank(rank)
    case rank
      when "branch_head" then content_tag(:span, "BRANCH HEAD", class: "fw-bold")
      when "rank_and_file" then content_tag(:span, "RANK & FILE", class: "fw-bold")
      when "analyst" then content_tag(:span, "ANALYST", class: "fw-bold")
      when "head" then content_tag(:span, "HEAD", class: "fw-bold")
      when "senior_officer" then content_tag(:span, "SENIOR OFFICER", class: "fw-bold")
      when "medical_director" then content_tag(:span, "MEDICAL DIRECTOR", class: "fw-bold")
    end
  end

  def payment_receipt_status(val)
    case val
    when "accepted" then content_tag(:small, val.to_s.capitalize, class: "text-success")
    when "rejected" then content_tag(:small, val.to_s.capitalize, class: "text-danger")
    end
  end

  def amount_color(val)
    if val < 0
      "text-danger"
    else
      "text-success"
    end
  end

  def count_decimal(num)
    str = num.to_s
    if str.include?('.')
      str.split('.').last.size
    else
      0
    end
  end

  def display_gross_premium(group_batches, coop_batches)
    if current_user.is_coop_user? && !current_user.userable.admin?
      to_curr(coop_batches.sum(:system_premium))
    else
      to_curr(group_batches.compute_gross_premium)
    end
  end

  def display_unused_premium(group_batches)
    to_curr(group_batches.get_unused_premiums(current_user))
  end

  def display_coop_service_fee(group_batches)
    to_curr(group_batches.compute_coop_commission)
  end

  def display_denied_premium(group_batches, group_remit)
    label = group_remit.pending? ? "For review" : "Denied"
    amount = to_curr(group_batches.get_denied_principal_premiums)
    content_tag(:span, "(#{amount})", style: "font-size: .8rem; color: var(--bs-red)")
  end

  def display_net_premium(group_batches, coop_batches)
    if current_user.is_coop_user? && !current_user.userable.admin?

      coop = current_user.userable.cooperative

      if coop.consolidated_remittance
        gross = coop_batches.sum(:system_premium)
        denied = group_batches.get_denied_principal_premiums
        coop_sf = group_batches.compute_coop_commission
        net = gross - denied - coop_sf
        to_curr(net)
      else
        number_to_currency(group_batches.compute_net_premium, unit: "₱", precision: 2)
      end

    else
      number_to_currency(group_batches.compute_net_premium, unit: "₱", precision: 2)
    end
  end

  def preserve_params_except(*excluded_params)
    excluded_params += [:controller, :action, :commit]
    params.except(*excluded_params)
  end
end
