class DashboardsController < ApplicationController
  include ProcessClaimHelper
  include CsvGenerator

    def admin
      @users = User.all
      @emp_users = User.where(userable_type: "Employee")
      @schedules = DemoSchedule.all
      @agreement_request = AgreementRequest.all
      start_date = params[:start_date]
      end_date = params[:end_date]

      @process_coverages = ProcessCoverage.where(process_date: nil)
    if start_date.present? && end_date.present?
      @process_claims = Claims::ProcessClaim.where(date_file: start_date.to_date.beginning_of_day..end_date.to_date.end_of_day)
      @agreements = Agreement.where(created_at: start_date.to_date.beginning_of_day..end_date.to_date.end_of_day)
      @loan_batches = LoanInsurance::Batch.where(created_at: start_date.to_date.beginning_of_day..end_date.to_date.end_of_day)
      @group_remits = GroupRemit.where(created_at: start_date.to_date.beginning_of_day..end_date.to_date.end_of_day)
      @finish_process = ProcessCoverage.where.not(process_date: nil)
                                        .where(process_date: start_date..end_date)
    else
      @process_claims = Claims::ProcessClaim.all
      @agreements = Agreement.all
      @loan_batches = LoanInsurance::Batch.all
      @group_remits = GroupRemit.all
      @finish_process = ProcessCoverage.where.not(process_date: nil)
    end
      # raise "errors"
      render :index
    end

    def actuarial
        @claim_reinsurance = Claims::ClaimReinsurance.where(status: 0)
        render :index
    end

    def claims
        @user_levels = current_user.user_levels.where(active: 1) if current_user

        # @for_evaluation = Claims::ProcessClaim.for_team(current_user.userable.team).where(claim_route: get_route_evaluators) if current_user.userable.employee_team.nil?
        @for_evaluation = Claims::ProcessClaim.where(claim_route: get_route_evaluators)
        case @claims_user_authority_level.name
        when "Claims Evaluator"
          current_teams = current_user.userable.teams
          @for_evaluation = Claims::ProcessClaim.where(claim_route: 4, user_id: current_teams.includes(employees: :user).pluck('users.id'))
        else
          @for_evaluation = Claims::ProcessClaim.where(user: current_user, claim_route: 3)
        end

        @coop_messages = Claims::ClaimRemark.where(coop: 1)
        @process_claims = Claims::ProcessClaim.where(date_file: Time.current.beginning_of_year..Time.current.end_of_year)
        # @process_claims = Claims::ProcessClaim.for_team(current_user.userable.team)

        @claim_reinsurances = Claims::ClaimReinsurance.all
        @claims_fund = Claims::CfAccount.all
        @cf_availments = Claims::CfAvailment.all
        @cf_replenishes = Claims::CfReplenish.all
        render :index
    end

    def coop
        @cooperative = current_user.userable.cooperative
        @coop_members = if !current_user.head?
                          @cooperative.coop_members.where(coop_branch: current_user.userable.coop_branch)
                        else
                          @cooperative.coop_members
                        end
                        
        @notifications = @cooperative.notifications
        @coop_messages = Claims::ClaimRemark.joins(process_claim: :cooperative).where(coop: true, cooperatives: { id: @cooperative.id })
        @process_claims = Claims::ProcessClaim.where(cooperative: @cooperative)

        @coop_group_remits = @cooperative.group_remits
        @pending_lppi = LoanInsurance::Batch.get_pending_lppi(@coop_group_remits)
        @pending_gyrt = Batch.get_pending_gyrt(@coop_group_remits)

        @group_remits_pending = @cooperative.group_remits.where(status: :pending)


        #for graphs
        @age_bracket = [
          ["18-65", @cooperative.get_age_demo("regular")],
          ["66-70", @cooperative.get_age_demo("66")],
          ["71-75", @cooperative.get_age_demo("71")],
          ["76-80", @cooperative.get_age_demo("76")],
          ["81-85", @cooperative.get_age_demo("81")]
        ]

        @gender_counts = [
          ["Male", @cooperative.coop_members.includes(:member).where(member: { gender: ['Male', "MALE", "M"] }).count],
          ["Female", @cooperative.coop_members.includes(:member).where(member: { gender: ['Female', "FEMALE", "F"] }).count],
          ["Other", @cooperative.coop_members.includes(:member).where(member: { gender: ['-', nil] }).count]
        ]
        render :index
    end

    def treasury
      @encoded_ors = Treasury::CashierEntry.where(employee: current_user.userable)
      @posted_ors = Treasury::CashierEntry.posted.where(employee: current_user.userable)
      @cancelled_ors = Treasury::CashierEntry.cancelled.where(employee: current_user.userable)
      # @for_approval_ors = Treasury::CashierEntry.for_approval.where(employee: current_user.userable)
      @pending_ors = Treasury::CashierEntry.pending.where(employee: current_user.userable)
      @checks = Treasury::BusinessCheck.where(employee: current_user.userable)
      @sent_checks = Treasury::BusinessCheck.where(employee: current_user.userable, status: :sent)
      @issued_checks = Treasury::BusinessCheck.where(employee: current_user.userable, status: :issued)
      @cancelled_checks = Treasury::BusinessCheck.where(employee: current_user.userable, status: :cancelled)

      # @need_approval = Treasury::CashierEntry.for_approval
      @payments = Payment.for_review
      @for_business_checks = Accounting::Check.approved.posted.where(claimable: false)
      @for_debit_advice = Accounting::DebitAdvice.approved.pending_payout

      render :index
    end

  # def actuarial
  #     @claim_reinsurance = Claims::ClaimReinsurance.where(status: 0)
  #     render :index
  # end

  # def claims
  #     @user_levels = current_user.user_levels.where(active: 1) if current_user
  #     @for_evaluation = Claims::ProcessClaim.where(claim_route: get_route_evaluators) if current_user.userable_type == "Employee" unless @claims_user_authority_level.nil?
  #     # unless @claims_user_authority_level == "Claims Evaluator" ||  @claims_user_authority_level == "COSO (Approver)" || @claims_user_authority_level == "President (Approver)"
  #     #   @for_evaluation = Claims::ProcessClaim.where(claim_route: 3)
  #     # end
  #     @coop_messages = Claims::ClaimRemark.where(coop: 1)
  #     @process_claims = Claims::ProcessClaim.all
  #     @claim_reinsurances = Claims::ClaimReinsurance.all
  #     @claims_fund = Claims::CfAccount.all
  #     @cf_availments = Claims::CfAvailment.all
  #     @cf_replenishes = Claims::CfReplenish.all
  #     render :index
  # end

  # def coop
  #     @cooperative = current_user.userable.cooperative
  #     @notifications = @cooperative.notifications
  #     @coop_messages = Claims::ClaimRemark.where(coop: 1)
  #     @process_claims = Claims::ProcessClaim.where(cooperative: @cooperative)

  #     @coop_group_remits = @cooperative.group_remits
  #     @pending_lppi = LoanInsurance::Batch.get_pending_lppi(@coop_group_remits)
  #     @pending_gyrt = Batch.get_pending_gyrt(@coop_group_remits)

  #     @group_remits_pending = @cooperative.group_remits.where(status: :pending)


  #     #for graphs
  #     @age_bracket = [
  #       ["18-65", @cooperative.get_age_demo("regular")],
  #       ["66-70", @cooperative.get_age_demo("66")],
  #       ["71-75", @cooperative.get_age_demo("71")],
  #       ["76-80", @cooperative.get_age_demo("76")],
  #       ["81-85", @cooperative.get_age_demo("81")]
  #     ]

  #     @gender_counts = [
  #       ["Male", @cooperative.coop_members.includes(:member).where(member: { gender: ['Male', "MALE", "M"] }).count],
  #       ["Female", @cooperative.coop_members.includes(:member).where(member: { gender: ['Female', "FEMALE", "F"] }).count],
  #       ["Other", @cooperative.coop_members.includes(:member).where(member: { gender: ['-', nil] }).count]
  #     ]
  #     render :index
  # end

  # def treasury
  #   @encoded_ors = Treasury::CashierEntry.where(employee: current_user.userable)
  #   @posted_ors = Treasury::CashierEntry.posted.where(employee: current_user.userable)
  #   @cancelled_ors = Treasury::CashierEntry.cancelled.where(employee: current_user.userable)
  #   @for_approval_ors = Treasury::CashierEntry.for_approval.where(employee: current_user.userable)
  #   @pending_ors = Treasury::CashierEntry.pending.where(employee: current_user.userable)
  #   @need_approval = Treasury::CashierEntry.for_approval
  #   @payments = Payment.for_review
  #   @for_business_checks = Accounting::Check.approved.posted.where(claimable: false)
  #   @for_debit_advice = Accounting::DebitAdvice.approved.pending_payout

  #   render :index
  # end

  def mis


    @encoded = GroupRemit.where(mis_entry: true, mis_user: current_user.id)
    @all_transmittals = Transmittal.all
    @not_encoded = Treasury::CashierEntry.posted.includes(:agreement).where.not(or_no: GroupRemit.pluck(:official_receipt))
    @transmitted = current_user.transmittals
    @with_ors = GroupRemit.where.not(id: TransmittalOr.with_ors_already).where(mis_entry: true, mis_user: current_user.id)
    @lppi_encoded = LoanInsurance::Batch.get_lppi_batches_count(current_user.id)
    @gyrt_encoded = Batch.get_gyrt_encoded(current_user.id)

    @corrected = LoanInsurance::Batch.corrected_batches
    @for_correction = LoanInsurance::Batch.get_for_corrected_batches(@corrected)

    render :index
  end

  def branch_head
    @user_levels = current_user.user_levels.where(active: 1) if current_user

    #UNDERWRITING
    teams = EmployeeTeam.where(employee: current_user.userable).pluck(:team_id)

    @overall_coverages = ProcessCoverage.where(team: current_user.userable.teams)
    @approved_coverages = @overall_coverages.where(status: :approved)
    @denied_coverages = @overall_coverages.where(status: :denied)
    @on_process_coverages = @overall_coverages.where(status: :for_process)

    @process_coverages_x = ProcessCoverage.team_process_coverages(teams)
    @for_process_coverages = @process_coverages_x.where(status: :for_process)
    @approved_process_coverages = @process_coverages_x.where(status: :approved)
    @request_reprocess_coverages = @process_coverages_x.where(reprocess_status: :reprocess_requested)
    @reassess_coverages = @process_coverages_x.where(status: :reassess)
    @denied_process_coverages = @process_coverages_x.where(status: :denied)
    @for_approval_pcs = @process_coverages_x.where(status: :for_head_approval, approver: current_user.userable)

    @coverages_total_processed = ProcessCoverage.where(status: [:approved, :denied, :reprocess])

    #CLAIMS
    case @claims_user_authority_level.name
    when "Claims Evaluator"
      current_teams = current_user.userable.teams
      @for_evaluation = Claims::ProcessClaim.where(claim_route: 4, user_id: current_teams.includes(employees: :user).pluck('users.id'))
    end

    @coop_messages = Claims::ClaimRemark.where(coop: 1)
    @process_claims = Claims::ProcessClaim.where(date_file: Time.current.beginning_of_year..Time.current.end_of_year)

    @claim_reinsurances = Claims::ClaimReinsurance.all
    @claims_fund = Claims::CfAccount.all
    @cf_availments = Claims::CfAvailment.all
    @cf_replenishes = Claims::CfReplenish.all

    render :index
  end

  def accounting
    date_range = params[:date_from]&.to_date&.beginning_of_day..params[:date_to]&.to_date&.end_of_day
    @check_vouchers = Accounting::Check.where(employee: current_user.userable, date_voucher: date_range)
    @debit_advices = Accounting::DebitAdvice.where(employee: current_user.userable, date_voucher: date_range)
    @journal_vouchers = Accounting::Journal.where(employee: current_user.userable, date_voucher: date_range)

    request = Accounting::VoucherRequest.pending
    @check_req = request.check_voucher
    @da_req = request.debit_advice
    @journal_req = request.journal_voucher

    render :index
  end

  def coso
    @user_levels = current_user.user_levels.where(active: 1) if current_user

    #UNDERWRITING
    @process_coverages = ProcessCoverage.includes(:group_remit).where.not(group_remit: { gross_premium: nil })
    @for_approval_pcs = ProcessCoverage.includes(:group_remit).where(status: :for_vp_approval)
    @approved_pcs = ProcessCoverage.includes(:group_remit).where(status: :approved)
    @denied_pcs = ProcessCoverage.includes(:group_remit).where(status: :denied)
    @pending_pcs = ProcessCoverage.includes(:group_remit).where(status: [:pending, :for_head_approval, :for_vp_approval])

    #CLAIMS
    @for_evaluation = Claims::ProcessClaim.where(claim_route: get_route_evaluators) if current_user.userable_type == "Employee" unless @claims_user_authority_level.nil?

    @coop_messages = Claims::ClaimRemark.where(coop: 1)
    @process_claims = Claims::ProcessClaim.all
    @claim_reinsurances = Claims::ClaimReinsurance.all
    @claims_fund = Claims::CfAccount.all
    @cf_availments = Claims::CfAvailment.all
    @cf_replenishes = Claims::CfReplenish.all

    @cooperatives = Cooperative.all

    @agreements = Agreement.all
    @lppi_agreements = @agreements.includes(:plan).where(plan: { acronym: "LPPI" })
    @gyrt_agreements = @agreements.includes(:plan).references(:plans).where("plans.acronym LIKE ?", "%GYRT%")

    @total_gross_premium = @process_coverages.sum(:gross_premium)
    @total_approved_gross_premium = @approved_pcs.sum(:gross_premium)
    @total_denied_gross_premium = @denied_pcs.sum(:gross_premium)
    @total_pending_gross_premium = @pending_pcs.sum(:gross_premium)
    # @total_gross_premium = @process_coverages.to_a.sum { |pc| pc.group_remit.gross_premium }
    # @total_approved_gross_premium = @approved_pcs.to_a.sum { |pc| pc.group_remit.gross_premium }
    # @total_denied_gross_premium = @denied_pcs.to_a.sum { |pc| pc.group_remit.gross_premium }
    # @total_pending_gross_premium = @pending_pcs.to_a.sum { |pc| pc.group_remit.gross_premium }

    render :index
  end

  def admin_marketing
    @cooperatives = Cooperative.all
    @teams = current_user.userable.teams
    # @agreements = current_user.userable.team&.agreements&.distinct(:plan) unless @team.nil?
    @agreements = Agreement.includes(:emp_agreements).where(emp_agreements: { team: @teams })
    @lppi_agreements = @agreements&.includes(:plan)&.where(plan: { acronym: "LPPI" })
    @gyrt_agreements = @agreements&.includes(:plan)&.references(:plans)&.where("plans.acronym LIKE ?", "%GYRT%")
    @no_agreements = Treasury::CashierEntry.where(agreement: nil).where.not(plan: nil)
    @agreement_request = AgreementRequest.all

    render :index
  end

  def prod_report
    if params[:emp_id].present?
      @date_from = Date.strptime(params[:date_from], "%m-%d-%Y")
      @date_to = Date.strptime(params[:date_to], "%m-%d-%Y")
      case params[:emp_id]
      when "0" then
        @emp = "PROCESS COVERAGES"
        @process_coverages = ProcessCoverage.get_reports(params[:process_type].to_i, @date_from, @date_to)
      else
        @emp = Employee.find(params[:emp_id])
        @process_coverages = @emp.get_process_coverages(params[:process_type].to_i, @date_from, @date_to)
      end
    else
      @process_coverages = ProcessCoverage.all
    end
  end

  def or_report
    if params[:date_from].present? and params[:date_to].present? and params[:branch].present?

      @date_from = Date.strptime(params[:date_from], "%m-%d-%Y")
      @date_to = Date.strptime(params[:date_to], "%m-%d-%Y")
      @branch = Branch.find(params[:branch])

      @cashier_entries = Treasury::CashierEntry.for_branch_filtered(@branch, @date_from, @date_to)
    else
      @cashier_entries = Treasury::CashierEntry.for_production
    end

    @pagy_ors, @filtered_ors = pagy(@cashier_entries, items: 15, link_extra: 'data-turbo-frame="pagination"')
  end

  def download_csv
    @cashier_entries = Treasury::CashierEntry.where(id: params[:cashier_entries])
    @branch = Branch.find(params[:branch])

    if @cashier_entries.nil? || @cashier_entries.empty?
      redirect_back fallback_location: or_report_dashboards_path, alert: "No record(s) found."
    else
      @title = "#{@branch.name} - #{params[:date_from]} to #{params[:date_to]} Production Report"
      or_csv(@cashier_entries, @title)
      # redirect_to prod_report_process_coverages_path, notice: "Report Downloading"
    end
  end

end
