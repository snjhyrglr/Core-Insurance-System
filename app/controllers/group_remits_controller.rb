class GroupRemitsController < InheritedResources::Base
  include Container
  include Counter
  include CsvGenerator
  include BatchesLoader

  before_action :authenticate_user!
  before_action :set_group_remit, only: %i[show edit update destroy submit payment gyrt_summary destroy_batches mis_return und_return detach_ar]
  # before_action :set_members, only: %i[new create edit update]

  def tracking
    @group_remits = GroupRemit.includes(:process_coverage, agreement: :cooperative).where.not(process_coverage: { status: :migrated })
  end

  def renewal

    @group_remit = GroupRemit.find_by(id: params[:id])

    renewal_result = @group_remit.renew(current_user)
    new_group_remit = renewal_result[:new_group_remit]

    respond_to do |format|
      if @group_remit.present?
        format.html { redirect_to group_remit_path(new_group_remit), notice: 'Group remit renewed' }
      end
    end
  end

  def submit

    return redirect_to coop_agreement_group_remit_path(@group_remit.agreement, @group_remit), alert: 'Unable to submit an empty list!' if @group_remit.batches.empty?
    # return redirect_to coop_agreement_group_remit_path(@group_remit.agreement, @group_remit), alert: "Please enter the official receipt number!" if @group_remit.mis_entry? && @group_remit.official_receipt.blank? && @group_remit.is_old_process?

    begin
      ActiveRecord::Base.transaction do
        @group_remit.set_under_review_status
        @group_remit.date_submitted = Date.today
        @group_remit.coop_branch = current_user.userable.coop_branch if current_user.is_coop_user?
        @group_remit.save!
        create_process_coverage(@group_remit)
        @group_remit.update_encoded_batches_to_for_review if @process_coverage.save!

        respond_to do |format|
          format.html { redirect_to coop_agreement_group_remit_path(@group_remit.agreement, @group_remit), notice: 'Enrollment list submitted' }
        end
      end
    rescue StandardError => e
      respond_to do |format|
        format.html { redirect_to coop_agreement_group_remit_path(@group_remit.agreement, @group_remit), alert: e.message }
      end
    end
  end

  def index
    @agreement = Agreement.find_by(id: params[:agreement_id])
    @cooperative = @agreement.cooperative
    @group_remits = @agreement.group_remits
  end

  def mis_return
    @process_coverage = @group_remit.process_coverage

    if @group_remit.update_attribute(:status, :pending)
      @process_coverage.process_remarks.create!(remark: 'Remittance returned to MIS', user: current_user.userable, status: :returned_to_mis)
      redirect_to @process_coverage, notice: 'Remittance returned to MIS for correction.'
    end
  end

  def und_return
    @process_coverage = @group_remit.process_coverage

    if @group_remit.update_attribute(:status, :under_review)
      @group_remit.update_encoded_batches_to_for_review
      @process_coverage.process_remarks.create!(remark: 'Remittance returned to UND', user: current_user.userable)
      redirect_to @group_remit, notice: 'Remittance returned to Underwriting for review.'
    end
  end

  def for_ors
    @requests = LifeInvoiceRequest.for_invoice_remittances(current_user.userable)

    # Apply date filtering if present
    if params[:date_from].present? && params[:date_to].present?
      start_date = Date.parse(params[:date_from]) rescue nil
      end_date = Date.parse(params[:date_to]) rescue nil

      if start_date && end_date
        @requests = @requests.where(created_at: start_date.beginning_of_day..end_date.end_of_day)
      end
    end

    @pagy, @pagy_requests = pagy(@requests, items: 10)

    respond_to do |format|
      format.html
      format.xlsx {
        response.headers['Content-Disposition'] = 'attachment; filename="life_invoice_requests_' + Date.current.strftime('%Y%m%d') + '.xlsx"'
      }
    end
  end

  def show
    if current_user.is_coop_user? && @group_remit.agreement.cooperative != @cooperative
      return redirect_to(request.referer || authenticated_root_path, alert: 'You are not authorized to access that page.')
    end

    load_data
    load_batches
    paginate_batches
    @batch_with_incorrect_prem = @group_remit.batches_with_incorrect_prem
  end

  def new
    @agreement = Agreement.find_by(id: params[:agreement_id])
    @group_remit = @agreement.group_remits.build
  end

  def create
    @agreement = Agreement.find_by(id: params[:agreement_id])
    @group_remit = @agreement.group_remits.build(type: 'Remittance')
    if current_user.is_mis?
      @group_remit.coop_branch = @cooperative.coop_branches.find_by(id: params[:coop_branch_id])
    elsif current_user.is_agent?
      agent = current_user.userable
      agreement = agent.agreements.where(id: @agreement).first
      @group_remit.coop_branch = @cooperative.coop_branches.find_by(id: agreement.cooperative_id)

    else
      @group_remit.coop_branch = current_user.userable.coop_branch
    end

    @group_remit.is_old_process = false
    pending_remittances = @agreement.group_remits.for_renewal_or_pending_remittances(current_user)
    anniversary_date = set_anniversary(@agreement.anniversary_type, params[:anniversary_id])

    last_pending_remittance = if params[:anniversary_id].present?
                                pending_remittances.where(anniversary_id: params[:anniversary_id]).last
                              else
                                pending_remittances.last
                              end

    # binding.pry

    return redirect_to coop_agreement_group_remit_path(@agreement, last_pending_remittance), alert: 'Please complete the pending list first.' if last_pending_remittance.present?

    return redirect_to coop_agreement_path(@agreement), alert: 'No anniversary date. Please contact the administrator.' if anniversary_date.nil? && @agreement.anniversary_type.downcase == 'single'

    GroupRemit.process_group_remit(@group_remit, anniversary_date, params[:anniversary_id])

    respond_to do |format|
      if @group_remit.save
        if params[:type] == 'BatchRemit'
          batch_remit = @agreement.group_remits.find_or_initialize_by(type: 'BatchRemit', coop_branch: @group_remit.coop_branch, expiry_date: @group_remit.expiry_date)

          if batch_remit.new_record? && current_user.is_coop_user?
            GroupRemit.process_group_remit(batch_remit, anniversary_date, params[:anniversary_id])
            batch_remit.set_name
          elsif current_user.is_mis?
            GroupRemit.process_group_remit(batch_remit, anniversary_date, params[:anniversary_id])
            batch_remit.set_name
          end

          @group_remit.update!(batch_remit_id: batch_remit.id)
        else
          @group_remit.update!(batch_remit_id: params[:batch_remit_id])
        end

        if params[:or_no].present?
          @group_remit.update!(official_receipt: params[:or_no])
          Treasury::CashierEntry.find_by(or_no: params[:or_no]).update!(group_remit: @group_remit)
        end

        if current_user.is_mis?
          @group_remit.update!(mis_entry: true, mis_user: current_user.id)
        end

        @group_remit.set_name
        format.html { redirect_to coop_agreement_group_remit_path(@agreement, @group_remit), notice: 'Group remit was successfully created.' }
      else
        format.html { redirect_to coop_agreement_path(@agreement), alert: @group_remit.errors.full_messages.join(', ') }
      end
    end
  end

  def edit
    @agreement = @group_remit.agreement
  end

  def update
    respond_to do |format|
      if @group_remit.update(group_remit_params)
        @group_remit.update(is_old_process: true)

        format.html { redirect_to @group_remit, notice: 'Invoice No updated' }
      else
        format.html { render :edit, status: :unprocessable_entity }
      end
    end
  end

  def destroy
    agreement = @group_remit.agreement

    respond_to do |format|
      if @group_remit.destroy!
        format.html { redirect_to coop_agreement_path(agreement), alert: 'Group remit was successfully deleted.' }
      end
    end
  end

  def destroy_batches
    # Your logic to destroy batches goes here
    if @group_remit.batches.destroy_all
      redirect_to coop_agreement_group_remit_remittances_path(@group_remit.agreement.id, @group_remit.id), alert: 'Members cleared'
    else
      redirect_to coop_agreement_group_remit_remittances_path(@group_remit.agreement.id, @group_remit.id), alert: 'Failed to clear members'
    end
  end

  def save_lppi_remit
    group_remit = GroupRemit.find(params[:id])
    coop_branch_id = current_user.userable.coop_branch.id
    cooperative = current_user.userable.cooperative

    coop_input = CoopInputStatus.find_or_initialize_by(
      group_remit_id: group_remit.id,
      coop_branch_id: coop_branch_id,
      cooperative: cooperative
    )

    coop_input.status = 1

    if coop_input.save
      redirect_to coop_agreement_group_remit_remittances_path(group_remit.agreement_id, group_remit.id), notice: 'Remittance Saved'
    else
      error_messages = coop_input.errors.full_messages.join(', ')
      redirect_to coop_agreement_group_remit_remittances_path(group_remit.agreement_id, group_remit.id),
                  alert: "Error saving: #{error_messages}"
    end
  end


  def undo_save_lppi_remit
    coop_branch_id = current_user.userable.coop_branch.id
    group_remit = GroupRemit.find(params[:id])

    input_status = CoopInputStatus.where(
      group_remit_id: group_remit.id,
      coop_branch_id: coop_branch_id,
      cooperative_id: current_user.userable.cooperative_id
    ).order(created_at: :desc).first

    if input_status&.saved?
      input_status.update(status: :pending)
      redirect_to coop_agreement_group_remit_remittances_path(group_remit.agreement_id, group_remit.id),
                  notice: 'Remittance unlocked. You may now add or edit members.'
    else
      error_messages = input_status&.errors&.full_messages&.join(', ') || 'Invalid state'
      redirect_to coop_agreement_group_remit_remittances_path(group_remit.agreement_id, group_remit.id),
                  alert: "Error saving: #{error_messages}"
    end
  end

  def detach_ar
    ref_receipt_id = params[:ref_receipt_id]

    if ref_receipt_id.present?
      @group_remit.detach_reference_receipt(ref_receipt_id)
      redirect_to coop_agreement_group_remit_path(@group_remit.agreement, @group_remit), notice: "AR detached successfully."
    else
      redirect_to coop_agreement_group_remit_path(@group_remit.agreement, @group_remit), alert: "No AR to detach."
    end
  end


  def gyrt_summary
    @batches = @group_remit.batches
    invoice = @group_remit.cashier_entries.find(params[:invoice_id]) if params[:invoice_id].present?
    @batches = invoice.batches if invoice.present?

    if @batches.empty?
      redirect_to @group_remit, alert: 'No listings to be download.'
    else
      gyrt_summary_csv(@batches, "#{@group_remit.name}-#{@group_remit.agreement.plan.acronym}")
    end
    # generate_csv(data, filename, balance = nil)
  end

  private

  def set_group_remit
    @group_remit = GroupRemit.includes(:batches).find(params[:id]).decorate
  end

  def set_members
    # @cooperative = Agreement.find(params[:agreement_id]).cooperative
    @cooperative = params[:agreement_id].present? ? Agreement.find(params[:agreement_id]).cooperative : @group_remit.agreement.cooperative
    @members = Member.coop_member_details(@cooperative.coop_members)
  end

  def group_remit_params
    params.require(:group_remit).permit(:or_date, :official_receipt, :name, :agreement_id, :anniversary_id,
      process_coverage_attributes: [:group_remit_id, :effectivity, :expiry], payments_attributes: [:id, :receipt, :_destroy] )
  end

  def set_anniversary(anniversary_type, anniv_id)
    if (anniversary_type.downcase == 'single' || anniversary_type.downcase == 'multiple')
      anniv_date = @agreement.anniversaries.find_by(id: anniv_id)
      if anniv_date.nil?
        Date.today.prev_month.end_of_month.next_year
      else
        anniv_date&.anniversary_date - 1.day
      end
    elsif (anniversary_type.downcase == '12 months' or anniversary_type.nil?)
      Date.today.prev_month.end_of_month.next_year
    end
  end

  def check_userable_type
    unless current_user.userable_type == 'CoopUser' or current_user.userable_type == 'Agent'
      render file: "#{Rails.root}/public/404.html", status: :not_found
    end
  end

  def load_data
    @agreement = @group_remit.agreement.decorate
    @anniversary = @group_remit.anniversary
    load_concerns
  end

  def load_concerns
    containers # controller/concerns/container.rb
    counters  # controller/concerns/counter.rb
  end

  def create_process_coverage(group_remit)
    @process_coverage = group_remit.build_process_coverage
    @process_coverage.effectivity = group_remit.effectivity_date
    @process_coverage.expiry = group_remit.expiry_date
    # @process_coverage.team_id = group_remit.agreement.emp_agreements.find_by(agreement: group_remit.agreement, active: true).team_id
    @process_coverage.branch = group_remit.agreement.cooperative&.geo_region&.branch
    @process_coverage.set_default_attributes
    group_remit.create_notification
    group_remit.batches.where(insurance_status: :encoded).update(insurance_status: :for_review) if @process_coverage.save!
  end

  def set_group_remit_and_agreement
    @group_remit = GroupRemit.find(params[:id])  # Ensure you fetch the correct group_remit
    @coop_agreement = @group_remit.coop_agreement
  end
end
