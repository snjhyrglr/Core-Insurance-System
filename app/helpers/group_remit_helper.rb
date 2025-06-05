module GroupRemitHelper
  def render_denied_members_btn(group_remit)
    if group_remit.denied_members.present?
      link_to group_remit_denied_members_path(group_remit), class: "ms-3 #{small_btn('outline-danger')} position-relative" do
        "<i class='bi bi-shield-fill-exclamation'></i> ".html_safe +
        content_tag(:span, 'Rejected') +
        content_tag(:span, class: "position-absolute top-0 start-100 translate-middle badge rounded-pill bg-warning text-dark") do
          '!'
        end
      end
    end
  end

  def render_batches(group_remit, batches, agreement)
    if group_remit.batches.exists?
      render batches, group_remit: group_remit, agreement: agreement
    else
      content_tag :tr do
        content_tag :td, 'No enrolled members', colspan: 10, class: "text-center"
      end
    end
  end

  #** LPPI **#

  def render_lppi_submit_btn(group_remit)
    # Only check CoopInputStatus if current user is a coop user
    
    if current_user.is_coop_user? && current_user.userable.admin?
      coop_id = current_user.userable.cooperative_id
    
      pending_status_exists = CoopInputStatus.where(
        group_remit_id: group_remit.id,
        cooperative_id: coop_id,
        status: :pending # Make sure the enum or value is correct
      ).exists?
    
      if pending_status_exists
        return content_tag :div, data: { bs_toggle: "tooltip", bs_placement: "top" }, title: "There are still pending coverages", style: "cursor: pointer" do
          content_tag :button, "Submit", class: "btn btn-sm btn-outline-primary", disabled: true
        end
      end
    end
    
  
    if group_remit.process_coverage.present?
      button_to und_return_group_remit_path(group_remit), method: :get, class: small_btn('success'), data: { turbo_confirm: 'Return to Underwriting?' } do
        "<i class='bi bi-send-fill'></i> Return".html_safe
      end
    else
      if current_user.is_mis? && group_remit.batches.where(premium: 0).exists?
        content_tag :div, data: { bs_toggle: "tooltip", bs_placement: "top" }, title: "Please complete coverages without premium", style: "cursor: pointer" do
          content_tag :button, "Submit", class: "btn btn-sm btn-outline-primary", disabled: true
        end
      # elsif group_remit.complete_health_decs?
      else
        button_to submit_loan_insurance_group_remit_path(group_remit), method: :get, class: small_btn('success'), data: { turbo_confirm: 'Submit this batch?' } do
          "<i class='bi bi-send-fill'></i> Submit".html_safe
        end
      # else
      #   content_tag :div, data: { bs_toggle: "tooltip", bs_placement: "top" }, title: "Please answer all health declaration", style: "cursor: pointer" do
      #     content_tag :button, "Submit", class: "btn btn-sm btn-outline-primary", disabled: true
      #   end
      end
    end
  end
  
  
  def render_save_lppi_remit_button(group_remit)
    return unless group_remit.is_pending_or_renewal?
    
    coop_branch_id = current_user.userable.coop_branch.id
    coop_id = current_user.userable.cooperative_id
  
    input_status = CoopInputStatus.where(
      group_remit_id: group_remit.id,
      coop_branch_id: coop_branch_id,
      cooperative_id: coop_id
    ).order(created_at: :desc).first
    

    puts "DEBUG: input_status = #{input_status.inspect}"


    if input_status&.saved?
      # Render "Undo Save" button
      button_to(
        undo_save_lppi_remit_coop_agreement_group_remit_path(group_remit.agreement_id, group_remit),
        method: :post,
        data: { turbo_confirm: 'Undo Save and allow editing?' },
        class: small_btn('warning')
      ) do
        "<i class='bi bi-arrow-counterclockwise'></i> Undo Save".html_safe
      end
    else
      # Render "Save" button
      button_to(
        save_lppi_remit_coop_agreement_group_remit_path(group_remit.agreement_id, group_remit),
        method: :post,
        data: { turbo_confirm: 'Save Remittance?' },
        class: small_btn('primary')
      ) do
        "<i class='bi bi-save-fill'></i> Save".html_safe
      end
    end
  end
  


  def render_lppi_delete_btn(group_remit)



  if @current_user.is_coop_user?
    coop = @current_user.userable.cooperative

    return if coop.consolidated_remittance && !@current_user.userable.admin?
  end


    if group_remit.is_pending_or_renewal?
      button_to loan_insurance_group_remit_path(group_remit), method: :delete, data: { turbo_confirm: 'Delete Batch?'}, class: small_btn('danger') do
        "<i class='bi bi-trash-fill'></i> Delete".html_safe
      end
    end
  end

  def remove_lppi_members_btn(group_remit)


    link_to "<i class='bi bi-arrow-clockwise'></i> Clear Members".html_safe,
    destroy_batches_loan_insurance_group_remit_path(group_remit),
      data: { turbo: false}, class: small_btn('danger'), onclick: "return confirm('Are you sure do you want to clear all members?')" if group_remit.is_pending?
  end
  
  def remove_gyrt_members_btn(group_remit)
    link_to "<i class='bi bi-arrow-clockwise'></i> Clear Members".html_safe,
    destroy_batches_coop_agreement_group_remit_path(group_remit.agreement_id, group_remit.id),
      data: { turbo: false}, class: small_btn('danger'), onclick: "return confirm('Are you sure do you want to clear all members?')" if group_remit.is_pending?
  end

  def coop_user_can_import?(user, group_remit)
  user.is_coop_user? &&
    !user.userable.admin? &&
    group_remit.branch_status_for(user.userable.coop_branch) == 'pending'
end


  
  


  def render_lppi_form(group_remit, batch, coop_members_select_options)
    plan = group_remit.agreement.plan.acronym

    if plan == "LPPI"
      render "loan_insurance/batches/form", batch: batch, coop_members_select_options: coop_members_select_options, group_remit_id: group_remit.id
    else
      render "loan_insurance/batches/sii_form", batch: batch, coop_members_select_options: coop_members_select_options, group_remit_id: group_remit.id
    end
  end

  #** CONDITIONS **#
  def group_remit_by_mis?(group_remit)
    (current_user.is_mis? and group_remit.mis_entry?)
  end

  def group_remit_by_coop?(group_remit)
    (current_user.is_coop_user? and !group_remit.mis_entry?)
  end

  def group_remit_by_agent?(group_remit)
    (current_user.is_agent?)
  end

  def group_remit_is_payable?(group_remit)
    ((group_remit.is_for_payment? or group_remit.reupload_payment?) && (group_remit.process_coverage&.approved?)) and (group_remit_by_mis?(group_remit) or group_remit_by_coop?(group_remit))
  end

  def group_remit_is_enrollable?(group_remit, current_user)
    if current_user.is_coop_user?
      branch_id = current_user.userable.coop_branch_id
      input_status = group_remit.coop_input_statuses.find { |s| s.coop_branch_id == branch_id }
  
      return (input_status.nil? || input_status.status == 'pending') &&
             group_remit.is_pending_or_renewal?
    end
  
    group_remit.is_pending_or_renewal? &&
      (group_remit_by_mis?(group_remit) || group_remit_by_coop?(group_remit) || group_remit_by_agent?(group_remit))
  end
  
  

  def expired_batch_remit?(group_remit)
    group_remit.expired? && group_remit.is_batch_remit?
  end

  def under_review_or_paid_remittance?(group_remit)
    (group_remit.under_review? || group_remit.paid?) && group_remit.is_remittance?
  end

  def pending_or_renewal_remittance?(group_remit)
    group_remit.is_pending_or_renewal? && group_remit.is_remittance?
  end

  def gr_is_not_created_by_user?(group_remit, current_user)
    (group_remit.mis_entry? and !current_user.is_mis?) or (!group_remit.mis_entry? and current_user.is_mis?)
  end

  #* GYRT ENROLLMENT BUTTONS *#
  def mis_gyrt_button(invoice)
    agreement = invoice.agreement
    batch_remit = agreement.get_current_batch_remit
    anniv_id = agreement.anniversaries[0]&.id unless batch_remit.nil? and agreement.anniversary_type_12_months?

    content_tag(:form,
      action: group_remits_path,
      method: :post,
      class: "inline-form",
      data: { turbo: false },
      onsubmit: "return confirm('Encode #{agreement.plan.name} for #{invoice.entriable}?')"
    ) do
      hidden_field_tag(:authenticity_token, form_authenticity_token) +
      hidden_field_tag(:agreement_id, agreement.id) +
      hidden_field_tag(:anniversary_id, anniv_id) +
      hidden_field_tag(:anniv_type, agreement.anniversary_type) +
      hidden_field_tag(:type, batch_remit.present? ? "Remittance" : "BatchRemit") +
      hidden_field_tag(:or_no, invoice.or_no) +
      hidden_field_tag(:batch_remit_id, batch_remit&.id) +
      hidden_field_tag(:c_id, invoice.entriable.id) +
      hidden_field_tag(:coop_branch_id, invoice.coop_branch.id) +
      submit_tag("Encode", class: small_btn('outline-primary'))
    end
  end
end
