class LoanInsurance::BatchesController < ApplicationController
  include NotificationHelper

  before_action :set_batch, only: %i[ show edit update destroy adjusted accept_adjustment cancel_coverage adjustments edit_birthdate update_birthdate cancel_md reconsider approve revert notify req_payment_form request_payment, remove_subrate]
  before_action :set_group_remit, only: %i[ new import edit filtered_batches add_remarks ]


  def req_payment_form
    @cooperative  = @batch.cooperative
  end

  def remove_subrate
    @batch.adjusted_coverages.where(status: :approved).destroy_all
    @batch.update(
      adjusted_prem: 0, 
      adjusted_unuse: 0, 
      adjusted_coop_sf: 0, 
      adjusted_agent_sf: 0, 
      adjusted_premium_due: 0, 
      substandard: false
    )

    redirect_to @batch.group_remit.process_coverage, notice: "Subrate removed."
  end

  def request_payment
    @full_payment_date = params[:loan_insurance_batch][:full_payment_date]
    @coop_bank = CoopBank.find(params[:loan_insurance_batch][:coop_bank])
    @particulars = params[:loan_insurance_batch][:particulars]
    @process_coverage = @batch.group_remit.process_coverage

    @unused_prem = @batch.compute_unused_premium(@full_payment_date)
    begin
      ActiveRecord::Base.transaction do
        if @batch.voucher_requests&.last&.vouchers&.pending_audit.present?
          # * put the check voucher to pending here
          @batch.voucher_request.vouchers.pending_audit.last.update(audit: :for_audit)
        else
          account_id = @coop_bank.id
          request = VoucherRequestService.new(@batch, @unused_prem, :refund, current_user, params[:pt].to_sym, account_id, nil, @particulars)

          if request.create_request
            @batch.batch_remarks.create!(remark: "Request for payment sent!", user: current_user, status: :pending)
            redirect_to process_coverage_path(@process_coverage), notice: "Request for payment sent!"
          else
            redirect_to process_coverage_path(@process_coverage), alert: 'Something went wrong'
          end
        end
      end
    end
  end

  def import
    import_service = CsvImportService.new(
      # @group_remit.agreement.plan.acronym == "SII" ? :sii : :lppi,
      :lppi,
      params[:file],
      @cooperative,
      @group_remit,
      current_user
    )

    import_result = import_service.import

    if import_result.is_a?(Hash)
      notice = "#{import_result[:added_members_counter]} members successfully added. #{import_result[:denied_members_counter]} members denied."
      if @group_remit.agreement.plan.acronym == "SII"
        redirect_to loan_insurance_group_remit_path(@group_remit, p: "sii"), notice: notice
      else
        redirect_to loan_insurance_group_remit_path(@group_remit), notice: notice
      end
    else
      if @group_remit.agreement.plan.acronym == "SII"
        redirect_to loan_insurance_group_remit_path(@group_remit, p: "sii"), notice: import_result
      else
        redirect_to loan_insurance_group_remit_path(@group_remit), notice: import_result
      end
    end
  end

  # GET /loan_insurance/batches
  def index
    @batches = LoanInsurance::Batch.all.order(created_at: :desc)
  end

  # GET /loan_insurance/batches/1
  def show
    @member = @batch.member_details
  end

  def find_loan
    @batch = LoanInsurance::Batch.find(params[:id])

    respond_to do |format|
      format.turbo_stream
    end
  end

  def show_unuse_batch
    # @batch = LoanInsurance::Batch.find(params[:id])
    @batch = LoanInsurance::Batch.find(params[:id])
    @prev_batch = LoanInsurance::Batch.find(@batch.unused_loan_id)
  end

  def modal_remarks
    @batch = LoanInsurance::Batch.find(params[:id])
    @group_remit = @batch.group_remit
    @agreement = @group_remit.agreement
  end

  # GET /loan_insurance/batches/new
  def new
    @batch = @group_remit.batches.build(
      terms: 6,
      loan_amount: 500_000,
      date_release: Date.today,
      date_mature: Date.today + 6.months,
      loan: LoanInsurance::Loan.first,
    )
    @coop_members = @cooperative.coop_members
    @group_remit_id = params[:group_remit_id]
    # @member = Member.find(1)
  end

  # GET /loan_insurance/batches/1/edit
  def edit
    @edit = true unless current_user.is_coop_user?
  end

  def edit_birthdate
  end

  # POST /loan_insurance/batches
  def create
    # raise 'errors'

    if params[:loan_insurance_batch][:coop_member_id].empty?
      return redirect_to loan_insurance_group_remit_path(params[:loan_insurance_batch][:group_remit_id]), alert: "Please select a member"
    end


    @coop_members = @cooperative.coop_members
    @group_remit_id = params[:loan_insurance_batch][:group_remit_id]
    agreement = GroupRemit.find(@group_remit_id).agreement
    # params[:loan_insurance_batch][:unused_loan_id] = params[:loan_insurance_batch][:unused_loan_id].to_i if params[:loan_insurance_batch][:unused_loan_id].present?
    params[:loan_insurance_batch][:loan_amount] = params[:loan_insurance_batch][:loan_amount].gsub(",", "").to_d
    @batch = LoanInsurance::Batch.new(batch_params)
    @batch.creator_id = current_user.id
    @batch.creator_type = current_user.userable.class.name
    @batch.loan_amount = nil if @batch.loan_amount <= 0

    if agreement.plan.acronym == "SII"
      result = @batch.sii_process_batch
    else
      # result = @batch.process_batch(params[:loan_insurance_batch][:encoded_premium], current_user)
      encoded_prem = params.dig(:loan_insurance_batch, :encoded_premium).presence&.to_d # convert and return the string to float and return nil if it is empty
      encoded_unused = params.dig(:loan_insurance_batch, :encoded_unused).presence&.to_d
      result = @batch.process_batch(encoded_prem, current_user, encoded_unused)
    end

    respond_to do |format|
      if current_user.is_mis? && @batch.save
        @batch.check_fme(current_user)
        if result != true
          @batch.batch_remarks.create!(remark: "No rate available for this coverage.",
            status: :pending,
            user: current_user.userable)
        end
        # comment temporarily for 03/11/25 demo
        # @batch.pfrs_coverage_save
        if agreement.plan.acronym == "SII"
          format.html { redirect_to loan_insurance_group_remit_path(params[:loan_insurance_batch][:group_remit_id], p: "sii"), notice: "Member added" }
        else
          format.html { redirect_to loan_insurance_group_remit_path(params[:loan_insurance_batch][:group_remit_id]), notice: "Member added" }
        end
      elsif (current_user.is_coop_user? || current_user.is_agent?)  && result == true && @batch.save
        @batch.check_fme(current_user)

        if agreement.plan.acronym == "SII"
          format.html { redirect_to loan_insurance_group_remit_path(params[:loan_insurance_batch][:group_remit_id], p: "sii"), notice: "Member added" }
        else
          format.html { redirect_to loan_insurance_group_remit_path(params[:loan_insurance_batch][:group_remit_id]), notice: "Member added" }
        end
      elsif (current_user.is_coop_user? || current_user.is_agent?) && result == :no_rate_for_age
        if agreement.plan.acronym == "SII"
          format.html {
            redirect_to loan_insurance_group_remit_path(params[:loan_insurance_batch][:group_remit_id], p: "sii"),
                        alert: "No available rate for member's age: #{@batch.age}"
          }
        else
          format.html {
            redirect_to loan_insurance_group_remit_path(params[:loan_insurance_batch][:group_remit_id]),
                        alert: "No available rate for member's age: #{@batch.age}"
          }
        end

      elsif (current_user.is_coop_user? || current_user.is_agent?) && result == :no_rate_for_amount
        if agreement.plan.acronym == "SII"
          format.html {
            redirect_to loan_insurance_group_remit_path(params[:loan_insurance_batch][:group_remit_id], p: "sii"),
                        alert: "No available rate for loan amount: #{ActionController::Base.helpers.number_to_currency(@batch.loan_amount, unit: "")}"
          }
        else
          format.html {
            redirect_to loan_insurance_group_remit_path(params[:loan_insurance_batch][:group_remit_id]),
                        alert: "No available rate for loan amount: #{ActionController::Base.helpers.number_to_currency(@batch.loan_amount, unit: "")}"
          }
        end
      else
        format.turbo_stream do
          if agreement.plan.acronym == "SII"
            render turbo_stream: turbo_stream.replace("new_loan_insurance_batch", partial: "loan_insurance/batches/sii_form", locals: { batch: @batch, coop_members: @coop_members, group_remit_id: @group_remit_id }),
                   status: :unprocessable_entity
          else
            render turbo_stream: turbo_stream.replace("new_loan_insurance_batch", partial: "loan_insurance/batches/form", locals: { batch: @batch, coop_members: @coop_members, group_remit_id: @group_remit_id }),
                   status: :unprocessable_entity
          end
        end
      end
    end
  end

  def adjusted
  end

  def accept_adjustment
    @adjusted = AdjustedCoverage.find(params[:ac])
    @batch.adjustment(params[:type], current_user, @adjusted)

    respond_to do |format|
      if @batch.save
        # msg = params[:type] == "prem" ? "Premium adjustment accepted" : "Coverage adjustment accepted"
        format.html { redirect_to current_user.userable_type == "Employee" ? @batch.group_remit.process_coverage : @batch.group_remit, notice: "Coverage adjusted." }
      else
        format.html { redirect_to @batch.group_remit.process_coverage, alert: "Coverage not adjusted." }
      end
    end
  end

  def cancel_coverage
    @batch.batch_remarks.build(
      remark: "Substandard Coverage not accepted.",
      user: current_user.userable,
      status: :denied,
    )
    respond_to do |format|
      if @batch.update(insurance_status: :denied)
        format.html { redirect_to @batch.group_remit, alert: "Coverage not accepted." }
      end
    end
  end

  def notify
    # binding.pry
    @process_coverage = ProcessCoverage.find_by(id: params[:process_coverage])
    @message = case params[:notif_type]
    when "substandard"
      "#{@batch.last_name}, #{@batch.first_name} is substandard."
    when "fme"
      "#{@batch.last_name}, #{@batch.first_name} is subject For Medical Exam (FME)."
    end
    @notification = @batch.coverage_notifications.build(message: @message, creator: current_user.userable, cooperative: @process_coverage.group_remit.agreement.cooperative, notif_type: params[:notif_type])

    if @notification.save
      if params[:type] == "substandard"
        notify_coop(
          "A member has been set as substandard.",
          "#{@batch.last_name}, #{@batch.first_name} is substandard.\n" \
          "Please view this <link>.\n",
          @process_coverage.group_remit.agreement.cooperative
        )
      end
      redirect_to @process_coverage, notice: "Cooperative is notified."
    end

  end

  # PATCH/PUT /loan_insurance/batches/1
  def update
    @group_remit = @batch.group_remit

    begin
      @batch.transaction do
        @batch.editor_type = current_user.userable.class.name
        @batch.editor_id = current_user.id

        if for_correction?
          birthdate = params.dig(:loan_insurance_batch, :birthdate)
          last_name = params.dig(:loan_insurance_batch, :last_name)
          first_name = params.dig(:loan_insurance_batch, :first_name)
          middle_name = params.dig(:loan_insurance_batch, :middle_name)

          new_details = {
            birthdate: [@batch.birthdate, birthdate],
            last_name: [@batch.last_name, last_name],
            first_name: [@batch.first_name, first_name],
            middle_name: [@batch.middle_name, middle_name],
          }
        end

        encoded_prem = params.dig(:loan_insurance_batch, :encoded_premium).presence&.to_d
        encoded_unused = params.dig(:loan_insurance_batch, :encoded_unused).presence&.to_d

        if current_user.is_und?
          @batch.adjusted_prem = encoded_prem
          @batch.adjusted_unuse = encoded_unused
          net_prem = @batch.adjusted_prem.to_d - @batch.adjusted_unuse.to_d
          @batch.adjusted_premium_due = net_prem > 0 ? net_prem : 0
        end

        @batch.update!(batch_params)
        # comment temporarily for 03/11/25 demo
        # @batch.pfrs_coverage_save
        @batch.rate = nil

        if for_correction?
          @batch.coop_member.member.update!(birth_date: birthdate, last_name: last_name, first_name: first_name, middle_name: middle_name)
        end

        result = case @batch.group_remit.agreement.plan.acronym
                   when 'LPPI' then @batch.process_batch(encoded_prem, current_user, encoded_unused)
                   when 'SII' then @batch.sii_process_batch(encoded_prem, current_user, encoded_unused)
                 end

        case result
          when :no_rate_for_amount
            raise ActiveRecord::RangeError
          when :no_dates
            raise ActiveRecord::RecordInvalid
        end

        if @batch.save!
          if for_correction?
            changed_details = new_details.map do |key, (old_val, new_val)|
                                # binding.pry
                                new_val = new_val.to_date if key == :birthdate
                                next if old_val == new_val
                                "#{key.to_s.humanize}: #{old_val} -> #{new_val}"
                              end.compact

            if changed_details.present?
              updated_details = changed_details.join(', ')
              @batch.batch_remarks.create!(remark: "Update coverage details: #{updated_details}", user: current_user, status: :corrected)
            end
          end
        end

        if current_user.is_und?
          redirect_to process_coverage_path(@group_remit.process_coverage), notice: "Loan details updated"
        else
          redirect_to loan_insurance_group_remit_path(batch_params[:group_remit_id]), notice: "Loan details updated"
        end
      end
    rescue ActiveRecord::RangeError => e
      @batch.errors.add(:loan_amount, "doesn't have a rate available")
      render :edit, status: :unprocessable_entity
    rescue ActiveRecord::RecordInvalid => e
      render :edit, status: :unprocessable_entity
    end

    # @batch.transaction do
    #   if @batch.update(batch_params)
    #     result = @batch.process_batch
    #   else

    #   # if result
    #   #   redirect_to loan_insurance_group_remit_path(batch_params[:group_remit_id]), notice: "Loan details was successfully updated"
    #   # else
    #   #   case result
    #   #   when :no_rate_for_amount
    #   #     redirect_to loan_insurance_group_remit_path(@batch.group_remit), alert: "No rate for the loan amount"
    #   #   when :no_rate_for_age
    #   #     redirect_to loan_insurance_group_remit_path(@batch.group_remit), alert: "No rate for the member's age"
    #   #   when :no_loan_rate
    #   #     redirect_to loan_insurance_group_remit_path(@batch.group_remit), alert: "No loan rate found"
    #   #   when :no_dates
    #   #     redirect_to loan_insurance_group_remit_path(@batch.group_remit), alert: "No effectivity date or expiry date"
    #   #   else
    #   #     redirect_to loan_insurance_group_remit_path(@batch.group_remit), alert: "Something went wrong. Please try again"
    #   #   end

    #   #   raise ActiveRecord::Rollback
    #   # end
    # end

    # if @batch.update(batch_params)
    #   redirect_to loan_insurance_group_remit_path(batch_params[:group_remit_id]), notice: "Batch was successfully updated."
    # else
    #   render :edit, status: :unprocessable_entity
    # end
  end

  def update_birthdate
    updated_birthdate = Date.parse(params[:loan_insurance_batch][:birthdate])
    @group_remit = @batch.group_remit
    @team = @group_remit.agreement.teams.first
    @process_coverage = @group_remit.process_coverage if @group_remit.process_coverage.present?

    begin
      @batch.transaction do
        @batch.coop_member.member.update!(birth_date: updated_birthdate)
        @batch.update!(birthdate: updated_birthdate)
        encoded_prem = @batch.premium
        encoded_unused = @batch.unused

        result = @batch.process_batch(encoded_prem, current_user, encoded_unused)

        case result
        when :no_rate_for_amount
          raise ActiveRecord::RangeError
        when :no_dates
          raise ActiveRecord::RecordInvalid
        end

        @batch.batch_remarks.build(status: :corrected, remark: "Birthdate updated: #{updated_birthdate}", user: current_user.userable)
        @batch.save!
        @team.notifications.create!(message: "Birthdate of member: #{@batch.coop_member} updated to #{updated_birthdate}", process_coverage: @process_coverage)

        redirect_to loan_insurance_group_remit_path(@group_remit), notice: "Birthdate updated"
      end
    rescue ActiveRecord::RangeError => e
      @batch.errors.add(:loan_amount, "doesn't have a rate available")
      render :edit_birthdate, status: :unprocessable_entity
    rescue ActiveRecord::RecordInvalid => e
      render :edit_birthdate, status: :unprocessable_entity
    end
  end

  def remove_unused
    batch = LoanInsurance::Batch.find(params[:id])
    # @unused_Loan = LoanInsurance::Batch.find(batch.unused_loan_id)

    # @unused_Loan.update!(status: :recent, terminate_date: nil)
    # batch.update!(unused_loan_id: nil, excess: 0)
    # loan_rate = LoanInsurance::Rate.find(batch.loan_insurance_rate_id)
    # batch.calculate_values(batch.group_remit.agreement, loan_rate)
    batch.remove_unused_loan
    batch.update!(unused_loan_id: nil, excess: 0)
    loan_rate = LoanInsurance::Rate.find(batch.loan_insurance_rate_id)
    batch.calculate_values(batch.group_remit.agreement, loan_rate)

    if batch.save!
      redirect_to loan_insurance_group_remit_path(batch.group_remit), alert: "Unused loan removed"
    end
  end

  def mis_health_dec
    batch = LoanInsurance::Batch.find(params[:id])

    if batch.update!(for_md: true)
      redirect_to process_coverage_path(batch.group_remit.process_coverage), alert: "Batch updated with health dec."
    end

  end

  # DELETE /loan_insurance/batches/1
  def destroy
    @batch.transaction do
      if @batch.unused_loan_id.present? and @batch.unused_loan_id != 0
        LoanInsurance::Batch.find(@batch.unused_loan_id).update(status: :recent)
      end

      if @batch.destroy!
        redirect_to loan_insurance_group_remit_path(@batch.group_remit), alert: "Member removed"
      end
    end
  end

  def terminate
    batch = LoanInsurance::Batch.find(params[:id])
    coop_member = batch.coop_member

    if batch.update(status: :terminated)
      batch.batch_remarks.create!(remark: "Loan terminated by the cooperative.", user: current_user, status: :terminated)

      redirect_to show_insurance_coop_member_path(coop_member), alert: "Member loan terminated"
    end
  end

  def cancel_md
    # raise 'errors'
    respond_to do |format|
      if @batch.update(insurance_status: :for_review, for_md: false)
        @batch.batch_remarks.where(status: :md_reco).destroy_all

        format.html { redirect_to @batch.group_remit.process_coverage, notice: "Cancel M.D. Recommendation" }
        format.turbo_stream { render turbo_stream: turbo_stream.update("approved_message", partial: "layouts/notification") }
      end
    end
  end

  def approve_all
    @process_coverage = ProcessCoverage.find(params[:process_coverage])

    UndProcess::ApproveAllJob.perform_async(@process_coverage.id)

    redirect_to process_coverage_path(@process_coverage), notice: "Approval process started in the background. Refresh later to see results."
  end

  def approve_all_without_checking
    @process_coverage = ProcessCoverage.find(params[:process_coverage])
    # @batches = @process_coverage.get_batches_not_denied

    # @batches.update!(insurance_status: :approved)
    UndProcess::ApproveNoCheckJob.perform_async(@process_coverage.id)

    redirect_to @process_coverage, notice: "All batches have been approved!"
  end

  def approve
    @index = params[:index].to_i
    @page = params[:current_page]
    @process_coverage = ProcessCoverage.find(params[:process_coverage])

    respond_to do |format|
      if @batch.update_attribute(:insurance_status, 0)
        format.html { redirect_to process_coverage_path(@process_coverage, p_batch: @page), notice: "Batch Approved!" }
        format.turbo_stream
      end
    end
  end

  def revert
    @index = params[:index].to_i
    @page = params[:current_page]
    @process_coverage = ProcessCoverage.find(params[:process_coverage])

    respond_to do |format|
      if @batch.update_attribute(:insurance_status, 3)
        format.html { redirect_to process_coverage_path(@process_coverage, p_batch: @page), notice: "Batch reverted back." }
        format.turbo_stream
      end
    end
  end

  def reconsider
    @process_coverage = ProcessCoverage.find(params[:process_coverage])

    if @batch.update(insurance_status: :reconsidered)
      @batch.batch_remarks.create!(remark: "Coverage reconsidered", user: current_user, status: :reconsidered)
      redirect_to @process_coverage, notice: "Batch reconsidered!"
    else
      redirect_to @process_coverage, alert: "Batch not reconsidered!"
    end
  end

  def adjustments
  end

  def filtered_batches
    # raise 'errors'
    @type = params[:type]
    @batches = @group_remit.get_filtered_batches(params[:type])
    @pagy_batches, @filtered_batches = pagy(@batches, items: 15, page_param: :f_batches, link_extra: 'data-turbo-frame="modal-xl"')
  end

  def add_remarks
    @batches = @group_remit.get_filtered_batches(params[:type])

    @result = LoanInsurance::Batch.add_remarks(@batches.pluck(:id), params[:type], current_user)

    respond_to do |format|
      if @result > 0
        format.html { redirect_to @group_remit.process_coverage, notice: "#{@result} batches set to pending." }
      else
        format.html { redirect_to @group_remit.process_coverage, alert: "No batch(es) updated." }
      end
    end
  end

  private
  # Only allow a list of trusted parameters through.
  def batch_params
    params.require(:loan_insurance_batch).permit(:group_remit_id, :coop_member_id, :loan_amount, :terms, :effectivity_date, :expiry_date, :date_release, :date_mature, :loan_insurance_loan_id, :unused_loan_id, :encoded_premium, :encoded_unused, :grace_period_prem, :last_name, :first_name, :middle_name, :birthdate)
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_batch
    @batch = LoanInsurance::Batch.find(params[:id])
  end

  def set_group_remit
    @group_remit = LoanInsurance::GroupRemit.find(params[:group_remit_id])
  end

  def for_correction?
    @coop_member = @batch.coop_member
    @coop_member.batch_remarks.present? && current_user.is_mis?
    # @batch.remarks_correction("for_correction").count > 0 && @batch.remarks_correction("corrected").count == 0
  end
end
