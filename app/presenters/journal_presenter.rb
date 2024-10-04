class JournalPresenter
  include Rails.application.routes.url_helpers
  include ActionView::Helpers::UrlHelper
  include ActionView::Context

  def initialize(journal, user)
    @journal = journal
    @user = user
  end

  def action_buttons
    return unless @user.is_accountant?

    if @journal.for_approval? and @user.head?
      post_button + remark_button
    elsif @journal.pending?
      submit_buttom + edit_button + remark_button
    elsif @journal.cancelled? or @journal.pending_audit?
      remarks_index_button
    end
  end

  private

  def submit_buttom
    link_to "Submit", for_approval_entry_ledgers_path(@journal, e_t: @journal.entry_type),
      class: 'btn btn-sm btn-success mt-1',
      data: {turbo_confirm: "Submit voucher for approval?"}
  end

  def edit_button
    link_to edit_accounting_journal_path(@journal),
      class: 'btn btn-sm btn-outline-primary mt-1',
      data: {turbo_frame: 'modal'}, title: 'Edit receipt' do
        "<i class='bi bi-pencil'></i> Edit".html_safe
      end
  end

  def post_button
    link_to post_entry_ledgers_path(@journal, e_t: @journal.entry_type),
      class: 'btn btn-sm btn-success mt-1',
      data: {turbo_confirm: "IMPORTANT: This process is not reversible. Post voucher?"} do
        "<i class='bi bi-check-circle-fill'></i> Post".html_safe
      end
  end

  def remark_button
    link_to new_accounting_check_remark_path(@journal, e_t: @journal.entry_type),
      data: {turbo_frame: 'reg_form_modal' },
      class: 'btn btn-sm btn-outline-danger mt-1',
      title: 'Cancel' do
        "<i class='bi bi-x-lg'></i> Cancel".html_safe
      end
  end

  def remarks_index_button
    link_to accounting_check_remarks_path(@journal, e_t: @journal.entry_type),
      class: 'btn btn-sm btn-outline-danger mt-1',
      data: {turbo_frame: 'reg_form_modal'} do
      "<i class='bi bi-card-list'></i> Remarks".html_safe
    end
  end
end
