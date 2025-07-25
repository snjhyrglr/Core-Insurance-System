module BatchRemitHelper
  def render_new_batch_form(agreement, current_user)
    anniv_type = agreement.anniversary_type&.downcase

    current_batch_remit = if current_user.is_coop_user?
                            agreement.group_remits.where(type: 'BatchRemit', coop_branch_id: current_user.userable.coop_branch_id)
                          else
                            agreement.group_remits.where(type: 'BatchRemit')
                          end
    if anniv_type.nil? || anniv_type == '12 months' || anniv_type.empty?
      current_batch_remit = current_batch_remit.where(effectivity_date: Date.today.beginning_of_month)
      batch_btn = new_batch_btn(current_batch_remit, agreement, "New Batch", anniv_id: nil)

      unless current_batch_remit.exists? && (current_user.is_coop_user? || current_user.is_mis?)
        render_modal_or_batch_btn(agreement, current_user, batch_btn)
      end
    elsif anniv_type == 'single' and (current_user.is_mis? || current_user.is_agent? || current_user.is_coop_user?)
      batch_btn = new_batch_btn(current_batch_remit, agreement, "Enroll Members", anniv_id: agreement.anniversaries.first&.id)

      render_modal_or_batch_btn(agreement, current_user, batch_btn)
    elsif anniv_type == 'multiple' and (current_user.is_mis? || current_user.is_agent?)
      batch_btn = new_batch_btn(current_batch_remit, agreement, "Enroll Members", anniv_id: nil)

      render_modal_or_batch_btn(agreement, current_user, batch_btn)
    end
  end

  def render_modal_or_batch_btn(agreement, current_user, batch_btn)
    if current_user.is_mis? || current_user.is_agent?
      render_modal_and_button(agreement, current_user, batch_btn)
    else
      batch_btn
    end
  end

  def new_batch_btn(current_batch_remit, agreement, form_name, anniv_id: nil)
    anniv_type = agreement.anniversary_type&.downcase

    return if current_batch_remit.exists? && anniv_type != 'multiple' && current_user.is_coop_user?

    form_with url: group_remits_path, method: :post, data: { turbo: false } do
      hidden_field_tag(:agreement_id, agreement.id) +
      hidden_field_tag(:anniversary_id, anniv_id) +
      hidden_field_tag(:anniv_type, anniv_type) +
      hidden_field_tag(:type, 'BatchRemit') +
      hidden_field_tag(:coop_branch_id, nil) +
      submit_tag(form_name, class: 'btn btn-sm btn-success')
    end
  end

  def remittance_form(group_remit)
    form_with url: group_remits_path, method: :post, data: { turbo: false } do
      hidden_field_tag(:agreement_id, group_remit.agreement.id) +
      hidden_field_tag(:anniversary_id, group_remit.anniversary&.id) +
      hidden_field_tag(:anniv_type, group_remit.agreement.anniversary_type) +
      hidden_field_tag(:type, 'Remittance') +
      hidden_field_tag(:batch_remit_id, group_remit.id) +
      hidden_field_tag(:coop_branch_id, group_remit.coop_branch_id) +
      button_tag(type: 'submit', class: 'btn btn-sm btn-success') do
        "<i class='bi bi-person-fill-add'></i> Enroll".html_safe
      end
    end
  end

  def render_modal_and_button(agreement, current_user, batch_btn)
    ApplicationController.renderer.render(
      partial: 'group_remits/branch_modal',
      locals: { agreement: agreement, current_user: current_user, passed_batch_form: batch_btn }
    ) +
    content_tag(:button, "<i class='bi bi-plus-lg'></i> New Batch".html_safe,
      class: 'btn btn-sm btn-success',
      data: {bs_toggle: "modal", bs_target: "#selectBranch"}
    )
  end

  def terms_12_months_and_within_effectivity?(agreement, group_remit)
    (agreement.anniversary_type == '12 Months' or agreement.anniversary_type.nil?) and group_remit.effectivity_date&.strftime('%B') == Date.today.strftime('%B')
  end

  def with_anniversary?(group_remit)
    group_remit.anniversary.present?
  end
end
