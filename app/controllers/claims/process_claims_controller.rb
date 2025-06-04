
class Claims::ProcessClaimsController < ApplicationController
  require 'csv'
  include ProcessClaimHelper

  load_and_authorize_resource
  before_action :set_process_claim, only: %i[ show edit update destroy show_coop show_ca claim_route claims_file
                                              claim_process update_status edit_ca update_ca print_sheet edit_coop
                                              update_coop approve_claim_debit get_process add_claim_approver request_payment]

  def cps_download
    respond_to do |format|
      format.csv do
        start_date = params[:start_date] || Date.today.beginning_of_month
        end_date = params[:end_date] || Date.today.end_of_day
        report_type = params[:location_type] 
        if current_user.admin?
          claim_coverage = Claims::ClaimCoverage.joins(process_claim: { cooperative: { geo_region: :branch } })
                                                .where(claim_coverages: { coverage_type: 'Current' })
                                                .where(process_claims: { date_file: start_date..end_date })
        else
          claim_coverage = Claims::ClaimCoverage.joins(process_claim: { cooperative: { geo_region: :branch } })
                                                .where(claim_coverages: { coverage_type: 'Current' })
                                                .where(process_claims: { date_file: start_date..end_date })
          if report_type == "branch"
            claim_coverage.where(branches: { id: @my_branch.id })
            file_ext = @my_branch.branch_code
          elsif report_type == "territory"
            claim_coverage.where(branches: { territory_id: @my_branch.territory_id })
            file_ext = @my_branch.territory.name
          else
            claim_coverage
          end
        end
        # raise 'eror

        send_data claim_coverage.to_csv,
              filename: "cps_#{start_date}_to_#{end_date}_#{file_ext}.csv",
              content_type: 'text/csv'
      end
    end
  end

  def get_process
    if params[:p] == "process"
      @process_claim.update(user: current_user)
    elsif params[:p] == "unprocess"
      @process_claim.update(user: nil)
    end

    return redirect_to claim_process_claims_process_claim_path(@process_claim)
  end

  def destroy_approver
    claim_approver = Claims::ClaimApprover.find(params[:ca])
    pc = claim_approver.process_claim
    if claim_approver.present?
      claim_approver.destroy
      return redirect_to claim_process_claims_process_claim_path(pc)
    end
  end

  def add_approver
    user = User.find(params[:u])
    approver_type = params[:at].to_i
    @process_claim.claim_approvers.create!(user: user, approver_type: approver_type)
    redirect_to claim_process_claims_process_claim_path(@process_claim), notice: "Add #{user} as approver."
  end

  def index
    # if params[:s] == "for_process"
    #   @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
    #                             .where(user_id: nil, branches: { id: @my_branch.id })
    #                             .where.not(entry_type: :coop)
    # elsif params[:s] == "coop_process"
    #   @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
    #                             .where(user_id: nil, entry_type: :coop, branches: { id: @my_branch.id })
    # elsif params[:s] == "get_by_user"
    #   @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
    #                             .where(user_id: current_user, branches: { id: @my_branch.id })
    #                             .where.not(entry_type: :coop)
    #                             .where.not(claim_route: :released)
    # elsif params[:s] == "get_by_user_coop"
    #   @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
    #                             .where(user_id: current_user, entry_type: :coop, branches: { id: @my_branch.id })
    #                             .where.not(claim_route: :released)
    # elsif current_user.userable_type == "CoopUser"
    #   @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
    #                             .where(cooperative_id: @my_coop)
    #                             .where.not(claim_route: :released)
    # elsif params[:s] == "get_by_set_user"
    #   @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
    #                             .where(user_id: params[:u], branches: { id: @my_branch.id })
    # elsif params[:s] == "evaluator"
    #   @process_claims = Claims::ProcessClaim.joins(:claim_approvers).where(claim_route: :evaluator_review, claim_approvers: { user: current_user } )
    # elsif params[:s] == "coso_evaluate"
    #   @process_claims = Claims::ProcessClaim.joins(:claim_approvers).where(claim_route: :evaluation_coso, claim_approvers: { user: current_user } )
    # else
    #   if current_user.is_coso?
    #     @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
    #                               .where(branches: { territory: @my_branch.territory })
    #   else
    #     @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
    #                               .where(branches: { id: @my_branch.id })
    #   end
    # end
    if params[:fy].present?
      @fiscal_year = FiscalYear.find(params[:fy]) 
    else  
      @fiscal_year = FiscalYear.find_by('start_date <= ? AND end_date >= ?', Date.today, Date.today)
    end
    @process_claims = case params[:s]
    when "for_process" then Claims::ProcessClaim.for_process(@my_branch.id)
    when "coop_process" then Claims::ProcessClaim.coop_process(@my_branch.id, @fiscal_year)
    when "get_by_user" then Claims::ProcessClaim.get_by_user(current_user, @my_branch.id)
    when "get_by_user_coop" then Claims::ProcessClaim.get_by_user_coop(current_user, @my_branch.id)
    when "get_by_set_user" then Claims::ProcessClaim.get_by_set_user(params[:u], @my_branch.id)
    when "evaluator" then Claims::ProcessClaim.evaluator(current_user)
    when "evaluator_view" then Claims::ProcessClaim.evaluator_view(current_user)
    when "coso_evaluate" then Claims::ProcessClaim.coso_evaluate(current_user)
    when "get_by_agent"
      # 👍 define inside the branch
      @my_region = GeoRegion.find_by(id: session[:region])
      @selected_year = session[:selected_year]
      @selected_fiscal_year = FiscalYear.find_by(name: session[:selected_year].to_i)
      Claims::ProcessClaim.get_by_agent(current_user, @my_region.branch_id).by_region_and_year(@my_region.id, @selected_fiscal_year)

    else
      if current_user.userable_type == "CoopUser"
        Claims::ProcessClaim.by_coop(@my_coop)
      elsif current_user.is_coso?
        Claims::ProcessClaim.by_coso(@my_branch.territory)
      elsif current_user.is_agent?
        @my_region = GeoRegion.find_by(id: session[:region])
        @selected_fiscal_year = FiscalYear.find_by(name: session[:selected_year].to_i)


        Claims::ProcessClaim.by_region_and_year(@my_region.id, @selected_fiscal_year)
      else
        Claims::ProcessClaim.by_branch(@my_branch.id)
      end
    end
    @q = @process_claims.ransack(params[:q])
    @process_claims = @q.result

    # use pagy
    @pagy, @process_claims = pagy(@process_claims, items: 5)

    respond_to do |format|
      format.html
      format.csv do
        start_date = params[:start_date] || Date.today.beginning_of_month
        end_date = params[:end_date] || Date.today.end_of_day

        claims = Claims::ProcessClaim.where(date_file: start_date..end_date)
        send_data claims.to_csv,
              filename: "claims_#{start_date}_to_#{end_date}.csv",
              content_type: 'text/csv'
        # send_data Claims::ProcessClaim.to_csv, filename: "Claims-#{Date.today}.csv", content_type: 'text/csv'
      end
    end
  end

  def index_coop
    @q = Claims::ProcessClaim.where(cooperative: @cooperative).ransack(params[:q])
    @process_claims = @q.result(distinct: true)
    # @process_claims = Claims::ProcessClaim.where(cooperative: @cooperative)
    @pagy, @process_claims = pagy(@process_claims, items: 5)
    render :index
  end

  def index_show
    @q = Claims::ProcessClaim.ransack(params[:q])
    @process_claims = @q.result(distinct: true)
    unless params[:p].nil?
      # @process_claims = Claims::ProcessClaim.for_team(current_user.userable.team).where(claim_route: params[:p])
      @process_claims = Claims::ProcessClaim.where(claim_route: params[:p])
      @display = Claims::ProcessClaim.get_route(params[:p].to_i).to_s.humanize.titleize
    end
    unless params[:s].nil?
      @process_claims = Claims::ProcessClaim.where(status: params[:s])
      case params[:s]
      when 0
        @display = 'Approved Claims'
      end
    end
    # use pagy
    @pagy, @process_claims = pagy(@process_claims, items: 5)
    render :index
    # raise "errors"
  end

  def index_claim_type
    # @q = Claims::ProcessClaim.for_team(current_user.userable.team).ransack(params[:q])
    @q = Claims::ProcessClaim.ransack(params[:q])
    @process_claims = @q.result(distinct: true)
    @claim_type = Claims::ClaimType.find(params[:p])
    @process_claims = @process_claims.where(claim_type: @claim_type)
    @pagy, @process_claims = pagy(@process_claims, items: 5)
    render :index
  end

  def print_sheet
    # respond_to do |format|
    #   format.html
    #   format.pdf do
    pdf = ClaimsPdf.new(@process_claim, view_context)
    send_data pdf.render,
      filename: "#{@process_claim.insurable.get_fullname}.pdf",
      type: 'application/pdf',
      disposition: 'inline',
      encoding: 'UTF-8'
    #   end
    # end
    # pdf = Prawn::Document.new
    # pdf = ClaimsPrintSheetPdf.new
    # pdf.text "Claims Processing Sheet"
    # pdf.text @process_claim.insurable.get_fullname.titleize, size: 15, style: :bold
    # pdf.text @process_claim.cooperative.name
    # send_data(pdf.render, filename: "#{@process_claim.insurable.get_fullname}.pdf", type: 'application/pdf', disposition: 'inline')
  end
  # GET /process_claims/1
  def show
  end

  def show_coop
    @agreement_benefit = AgreementBenefit.where(agreement: @process_claim.agreement)
    @claim_type_document = Claims::ClaimTypeDocument.where(claim_type: @process_claim.claim_type)
    @claim_type_document_ids = @process_claim.claim_attachments.pluck(:claim_type_document_id)
    @required_documents = @claim_type_document.where.not(id: @claim_type_document_ids)
    @voucher = @process_claim.voucher_requests&.last&.vouchers&.where(audit: [:pending_audit, :for_audit])&.last
    @audit_remarks = @check&.remarks
  end

  def show_ca
    if @process_claim.debit_advice?
      @bank = @process_claim.voucher_request.account
    end
  end
  # GET /process_claims/new
  def new
    @process_claim = Claims::ProcessClaim.new
    @claim_documents = @process_claim.claim_documents.build
    @coop_member = CoopMember.find(params[:coop_member_id])
    @agreement = Agreement.find(params[:agreement_id])
    @group_remit = @agreement.group_remits.joins(:batches)
                           .where(batches: { coop_member_id: @coop_member.id })
                           .order('group_remits.created_at DESC')
                           .limit(1)
                           .first
    @batch = @group_remit.batches.find_by(coop_member_id: @coop_member.id)

  end

  def new_coop
    # if params[:lb].present?
    #   @loan_batch = LoanInsurance::Batch.find(params[:lb])
    # end

    # raise "error"
    @process_claim = Claims::ProcessClaim.new
    @process_claim.agreement = Agreement.find(params[:a]) if params[:a].present?
    @process_claim.agreement_benefit = AgreementBenefit.find(params[:ab]) if params[:ab].present?
    @coop_member = CoopMember.find(params[:cm])
    @process_claim.insurable = @coop_member
    @process_claim.cooperative = @coop_member.cooperative
    @process_claim.date_file = Date.today
    @process_claim.date_incident = Date.today
    if Rails.env.development?
      set_dummy_value
    end
  end

  def new_ca
    # raise "errors"
    @process_claim = Claims::ProcessClaim.new
    @coop_member = CoopMember.find(params[:cm])
    @process_claim.insurable = @coop_member
    @process_claim.cooperative = @coop_member.cooperative
    @process_claim.date_file = Date.today
    @process_claim.date_incident = Date.today
    @claim_cause = @process_claim.build_claim_cause
    @agreement = Agreement.where(cooperative: @process_claim.cooperative)
    set_dummy_value if Rails.env.development?
  end

  def create_coop
    # raise "errors"
    # if params[:lb].present?
    #   @loan_batch = LoanInsurance::Batch.find(params[:lb])
    # end

    @process_claim = Claims::ProcessClaim.new(process_claim_params)
    @process_claim.entry_type = :coop
    @process_claim.claim_route = :coop_file
    @process_claim.status = :pending
    @rel_css = process_claim_params[:relationship].empty? ? 'is-invalid' : 'is-valid'
    @coop_member = @process_claim.insurable
    @process_claim.date_file = Date.today
    # @process_claim.date_incident = Date.today

    respond_to do |format|
      if @process_claim.save
        if @loan_batch.present?
          @loan_batch.process_claim_id = @process_claim.id
          @loan_batch.save!
        end

        @process_claim.process_tracks.create(route_id: 0, user: current_user)
        format.html { redirect_to show_coop_claims_process_claim_path(@process_claim), notice: 'Claims was successfully added.' }
        format.json { render :show, status: :created, location: @anniversary }
      else
        format.html { render :new_coop, status: :unprocessable_entity }
        format.json { render json: @process_claim.errors, status: :unprocessable_entity }
        # format.turbo_stream { render :form_update, status: :unprocessable_entity }
      end
    end
  end

  def create_ca
    @process_claim = Claims::ProcessClaim.new(process_claim_params)
    @process_claim.entry_type = :claim
    @process_claim.claim_route = :analyst_file if @process_claim.id.nil?
    @process_claim.status = :pending
    @agreement = Agreement.find(params[:claims_process_claim][:agreement_id])
    @process_claim.agreement_benefit_id = nil if @agreement.plan.rated?

    # @process_claim.micro = 1 if @process_claim.agreement.plan.micro

    # raise "errors"

    respond_to do |format|
      if @process_claim.save
        @process_claim.process_tracks.create(route_id: 17, user: current_user)
        format.html { redirect_to claim_process_claims_process_claim_path(@process_claim), notice: 'Claims was successfully added.' }
        format.json { render :show, status: :created, location: @process_claim }
      else
        format.html { render :new_ca, status: :unprocessable_entity, alert: 'Please check the form' }
        format.json { render json: @process_claim.errors, status: :unprocessable_entity }
        # format.turbo_stream { render :form_update, status: :unprocessable_entity }
      end
    end
  end

  def update_ca
    process_claim_params['agreement_benefit_id'] = '' if @process_claim.agreement.plan.rated?
    # raise "error"
    if @process_claim.update(process_claim_params)
      redirect_to claim_process_claims_process_claim_path(@process_claim), notice: 'Process claim was successfully updated.'
    else
      render :edit, status: :unprocessable_entity
    end
    # end
  end

  # GET /process_claims/1/edit
  def edit
    @coop_member = @process_claim.insurable
  end

  def edit_ca
    if @process_claim.claim_cause.nil?
      @claim_cause = @process_claim.build_claim_cause
    end
  end

  def claims_file
    if @process_claim.claim_cause.present?
      @claim_cause = @process_claim.claim_cause
    else
      @claim_cause = @process_claim.build_claim_cause
    end
    @process_claim.date_file = Date.today if @process_claim.date_file.nil?
  end

  def claim_process
    # @voucher = @process_claim.voucher_requests&.last&.vouchers&.where(audit: [:pending_audit, :for_audit])&.last
    @payment_request = @process_claim.voucher_requests&.last
    @audit_remarks = @voucher&.remarks
    @cooperative = @process_claim.cooperative
    # @payout_type = @process_claim.voucher_requests&.last&.vouchers&.where(audit: [:pending_audit, :for_audit])&.last
    @audit_remarks = @payout_type&.remarks
    unless @process_claim.claim_reinsurance.nil?
      @reinsurers = Reinsurer.all
      @claim_reinsurance = @process_claim.claim_reinsurance
      @coverage_reinsurances = Claims::ClaimCoverageReinsurance.where(claim_reinsurance: @claim_reinsurance)
    end
    # if @process_claim.debit_advice?
    #   @bank = @process_claim.voucher_request.account
    # end
  end

  def approve_claim_debit
    @cooperative  = @process_claim.cooperative
  end

  def request_payment
    # @process_claim.update!(claim_route: @claim_track.route_id, status: :approved, payment: 1)
    begin
      ActiveRecord::Base.transaction do
        # @process_claim.update!(claim_route: @claim_track.route_id, status: :approved, approval: 1)

        if @process_claim.voucher_requests&.last&.vouchers&.pending_audit.present?
          # * put the check voucher to pending here
          @process_claim.voucher_request.vouchers.pending_audit.last.update(audit: :for_audit)
        else
          account_id = process_claim_params[:coop_bank]
          request = VoucherRequestService.new(@process_claim, @process_claim.get_benefit_claim_total, :claims_payment, current_user, params[:pt].to_sym, account_id)

          if request.create_request
            redirect_to claim_process_claims_process_claim_path(@process_claim), notice: "Request for payment sent!"
          else
            redirect_to claim_process_claims_process_claim_path(@process_claim), alert: 'Something went wrong'
          end
        end
      end
    rescue ActionController::ParameterMissing
      redirect_to claim_process_claims_process_claim_path(@process_claim), alert: 'Please choose a bank'
    end
  end

  def claim_route

    @claim_track = @process_claim.process_tracks.build
    @claim_track.route_id = params[:p]
    @claim_track.user_id = current_user.id
    # CHANGE STATUS SET ROUTE

    unless params[:s].nil?
      @claim_track.status = params[:s].to_i
      # @process_claim.get_approvers(current_user, @claims_user_authority_level)
      unless @claim_track.reconsider?
        # @claim_track.route_id = approver_routes(@process_claim,@claims_user_authority_level.maxAmount, @claim_track.status)
        @claim_track.route_id = 3
        # if @process_claim.check_authority_level(@claims_user_authority_level.maxAmount)
        @process_claim.update(status: :denied) if @claim_track.denied?
        @process_claim.update(status: :approved) if @claim_track.approved?
        @process_claim.update(status: :pending) if @claim_track.pending?

        # end
        unless @claims_user_reconsider.nil?
          if @process_claim.check_authority_level(@claims_user_reconsider.maxAmount)
            @process_claim.update(status: :reconsider_denied) if @claim_track.reconsider_denied?
            @process_claim.update(status: :reconsider_approved, approval: 1) if @claim_track.reconsider_approved?
          end
        end
        return redirect_to claim_process_claims_process_claim_path(@process_claim), notice: "Status change to #{@claim_track.status.humanize}"
      else
        @claim_track.route_id = 10 if @process_claim.claim_review?
        @process_claim.update!(status: :reconsider)
      end
    end

    # CHECK THE ATTACH DOCUMENTS

    if @process_claim.coop_file? || @process_claim.analyst_file? || @process_claim.incomplete_document?
      document_status = @process_claim.attach_document_status
      @status_message = document_status[:status_message]
      status = document_status[:status]
      # return redirect_to show_coop_claims_process_claim_path(@process_claim), alert: @status_message if status && current_user.userable_type == 'CoopUser'
      return redirect_to claim_process_claims_process_claim_path(@process_claim), alert: @status_message if status && current_user.userable_type == 'Employee'
    end

    if @claim_track.route_id == 3
      if @process_claim.cause.nil? || @process_claim.claim_type_nature.nil?
        # raise "errors"
        return redirect_to claim_process_claims_process_claim_path(@process_claim), alert: 'Must input cause and nature of claim'
      end
    end


    respond_to do |format|
      if @claim_track.save
        unless @claim_track.reconsider?
          case @claim_track.route_id
          when 1
            @process_claim.update!(claim_route: @claim_track.route_id, status: :filing, claim_filed: 0, processing: 0, approval: 0, payment: 0)
          when 2
            # @process_claim.import_product_benefit if @process_claim.documentation_review?
            @process_claim.update!(claim_route: @claim_track.route_id, status: :assessment, claim_filed: 1, processing: 0, approval: 0, payment: 0)
            if @process_claim.claim_benefits.empty?
              @process_claim.get_lppi_benefits if @process_claim.agreement.plan.rated?
              @process_claim.get_group_benefits unless @process_claim.agreement_benefit.nil?
            end
            # raise "errors"
          when 3
            return redirect_to claim_process_claims_process_claim_path(@process_claim), alert: 'Please provide your recommendation.' if @process_claim.claim_remarks.empty?
            unless @process_claim.check_claim_amount
              return redirect_to claim_process_claims_process_claim_path(@process_claim), alert: 'Claim Benefits, Coverage, and Distribution must be equal.'
            else
              @process_claim.update!(claim_route: @claim_track.route_id, status: :evaluation, processing: 1)
            end
          when 8
            # @process_claim.update!(claim_route: @claim_track.route_id, status: :approved, payment: 1)
            # ActiveRecord::Base.transaction do
            #   @process_claim.update!(claim_route: @claim_track.route_id, status: :approved, approval: 1)

            #   if @process_claim.voucher_requests&.last&.vouchers&.pending_audit.present?
            #     # * put the check voucher to pending here
            #     @process_claim.voucher_request.vouchers.pending_audit.last.update(audit: :for_audit)
            #   else
            #     account_id = process_claim_params[:coop_bank] if params[:pt] == 'debit_advice'
            #     request = VoucherRequestService.new(@process_claim, @process_claim.get_benefit_claim_total, :claims_payment, current_user, params[:pt].to_sym, account_id)

            #     if request.create_request
            #       format.html { redirect_to claims_process_claims_path(@process_claim), notice: "#{@process_claim.claim_route.to_s.humanize.titleize} status"  }
            #     else
            #       format.html { redirect_to claim_process_claims_process_claim_path(@process_claim), alert: 'Something went wrong' }
            #     end
            #   end
            # end
          when 18
            @process_claim.update!(claim_route: @claim_track.route_id, status: :denied_due_to_non_compliance)
          when 19
            @process_claim.update!(claim_route: @claim_track.route_id, status: :pending)
          when 24
            @process_claim.update!(claim_route: @claim_track.route_id, status: :pending)
            return redirect_to edit_ca_claims_process_claim_path(@process_claim)
          when 30
            @process_claim.update!(claim_route: @claim_track.route_id, claim_filed: 1, processing: 1, approval: 1, payment: 1)
          else
            @process_claim.update!(claim_route: @claim_track.route_id)
          end
        end

        if current_user.userable_type == 'Employee'
          return redirect_to claim_process_claims_process_claim_path(@process_claim), notice: "#{@process_claim.claim_route.to_s.humanize.titleize} status"
        else
          return redirect_to show_coop_claims_process_claim_path(@process_claim), notice: "#{@process_claim.claim_route.to_s.humanize.titleize} status"
        end
      end
    end
  end

  # PATCH/PUT /process_claims/1
  def update
    # raise "error"
    if @process_claim.update(process_claim_params)
      if @process_claim.claim_filed?
        redirect_to index_show_claims_process_claims_path(p: 2), notice: 'Process claim was successfully updated.'
      else
        redirect_to index_show_process_claims_path(p: 3), notice: 'Process claim was successfully updated.'
      end
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def edit_coop
  end

  def update_coop
    if @process_claim.update(process_claim_params)
      if @process_claim.coop_file?
        redirect_to show_coop_claims_process_claim_path(@process_claim), notice: 'Process claim was successfully updated.'
      end
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /process_claims/1
  def destroy
    @coop_member = @process_claim.insurable
    @cooperative = @process_claim.cooperative

    @process_claim.destroy
    redirect_to show_insurance_coop_member_path(@coop_member), alert: 'Claim cancelled' if current_user.userable_type == 'CoopUser'
    redirect_to index_show_claims_process_claims_path, alert: 'Claim cancelled' if current_user.userable_type == 'Employee'

  end

  # def claims_dashboard
  #   @user_levels = current_user.user_levels.where(active: 1) if current_user
  #   @for_evaluation = Claims::ProcessClaim.where(claim_route: get_route_evaluators) if current_user.userable_type == "Employee"
  #   # unless @claims_user_authority_level == "Claims Evaluator" ||  @claims_user_authority_level == "COSO (Approver)" || @claims_user_authority_level == "President (Approver)"
  #   #   @for_evaluation = Claims::ProcessClaim.where(claim_route: 3)
  #   # end
  #   @coop_messages = Claims::ClaimRemark.where(coop: 1)
  #   @process_claims = Claims::ProcessClaim.all
  #   # end
  #   # raise "errors"
  # end

  private
  # Use callbacks to share common setup or constraints between actions.
  def set_process_claim
    @process_claim = Claims::ProcessClaim.find(params[:id])
    @loan_batch = @process_claim.loan_batch if @process_claim.loan_batch.present?
  end

  # Only allow a list of trusted parameters through.
  def process_claim_params
    params.require(:claims_process_claim).permit(:coop_bank, :claim_retrieval_id, :claim_type_nature_id, :cooperative_id, :coop_member_id, :claim_route, :agreement_id, :agreement_benefit_id, :batch_id, :coop_member_id, :cause_id, :claim_type_id, :date_file, :claim_filed, :processing, :approval, :payment, :coop_member_type, :date_incident, :entry_type, :claimant_name, :claimant_email, :claimant_contact_no, :nature_of_claim, :agreement_benefit_id, :relationship, :old_code, :user_id, :insurable_type, :insurable_id, :coop_branch_id, :date_release, :mode_payment,
      claim_documents_attributes: [:id, :document, :document_type, :_destroy],
      process_tracks_attributes: [:id, :description, :route_id, :trackable_type, :trackable_id ],
      claim_benefits_param: [:id, :benefit_id, :amount, :status],
      claim_cause_attributes: [:id, :acd, :ucd, :osccd, :icd, :postmortem, :cause_of_incident],
      claim_coverage_attributes: [:id, :amount_benefit, :coverage_type, :coverageale],
      claim_remark_attributes: [:id, :user_id, :status, :remark, :coop, :read],
      claim_attachment_attributes: [:id, :claim_type_id, :doc],
      claim_confinement_attributes: [:id, :date_admit, :date_discharge, :terms, :amount],
      claim_reinsurance_attributes: [:id, :status])
  end

  def set_dummy_value
    first_name = FFaker::NamePH.first_name
    @process_claim.claimant_name = first_name + ' ' + FFaker::NamePH.last_name
    @process_claim.claimant_contact_no = FFaker::PhoneNumber.phone_number
    @process_claim.claimant_email = first_name + '@gmail.com'
  end
end
