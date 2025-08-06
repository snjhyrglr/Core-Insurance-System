class DashboardsController < ApplicationController
  include ProcessClaimHelper
  include CsvGenerator

  def admin
    @users = User.all
    @emp_users = User.where(userable_type: 'Employee')
    @schedules = DemoSchedule.all
    @agreement_request = AgreementRequest.all
    start_date = params[:start_date]
    end_date = params[:end_date]
    @process_coverages = ProcessCoverage.where(process_date: nil)
    @process_coverages_without_branch = ProcessCoverage.where(branch: nil).where.not(status: :migrated)

    if start_date.present? && end_date.present?
      @process_claims = Claims::ProcessClaim.where(date_file: start_date.to_date.beginning_of_day..end_date.to_date.end_of_day)
      @agreements = Agreement.where(deleted: 0, created_at: start_date.to_date.beginning_of_day..end_date.to_date.end_of_day)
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
    @territory = Territory.all
    # raise "errors"
    render :index
  end

  def agent
    if current_user.userable.is_a?(Agent)
      @agent = current_user.userable
      @target_region = Target.where(agent: @agent).pluck(:geo_region_id).uniq

      # Default to the first region if none is selected
      session[:region] = params[:region] if params[:region].present?
      session[:region] ||= @target_region.first
      region = session[:region]
      @region_name = GeoRegion.find_by(id: session[:region])&.name

      @region = GeoRegion.find_by(id: session[:region])

      @branch_id = @region&.branch_id


      # @targets = Target.where(agent: @agent, geo_region_id: region)

      @fiscal_years = FiscalYear.all
      session[:selected_year] = params[:selected_year] if params[:selected_year].present?
      session[:selected_year] ||= Time.now.year
      @selected_year = session[:selected_year]
      @selected_fiscal_year = FiscalYear.find_by(name: session[:selected_year].to_i)

      @targets = Target.where(agent: @agent, geo_region_id: region, fiscal_year_id: @selected_fiscal_year&.id)


      # Get the territory name. Ex. -> ["Luzon"] to "Luzon"
      @territory = @targets.map { |t| t.territory.name }
                          .uniq
                          .join(', ')

      @agreements = @agent.agreements.joins(:cooperative, :targets)
                                     .where(agent: @agent)
                                     .where(cooperatives: { geo_region_id: region })
                                     .distinct




      # Get only plans that are in agent_targets
      target_plans = Plan.joins(:targets).where(targets: { agent: @agent }).distinct.pluck(:name)

      # Get agreement counts only for these plans
      agreements_by_plan = @agreements.joins(:plan)
                                  .where(plans: { name: target_plans })
                                  .group('plans.name')
                                  .count


      @group_remits_total = GroupRemit.where(agreement: @agreements)
                                      .where(
                                        "(or_date IS NOT NULL AND EXTRACT(YEAR FROM or_date) = ?) 
                                        OR (or_date IS NULL AND date_submitted IS NOT NULL AND EXTRACT(YEAR FROM date_submitted) = ?) ",
                                        @selected_year, @selected_year
                                      )
      

      
      @group_remits_pending = GroupRemit
                                      .where(agreement: @agreements)
                                      .where.not(status: :paid)
                                      .where(
                                        "(or_date IS NOT NULL AND EXTRACT(YEAR FROM or_date) = ?) 
                                        OR (or_date IS NULL AND date_submitted IS NOT NULL AND EXTRACT(YEAR FROM date_submitted) = ?) ",
                                        @selected_year, @selected_year
                                      )      
      # Fill missing plans with "No Available Data Yet"
      @full_plans_data = target_plans.index_with { |plan| agreements_by_plan[plan] || 'No Available Data Yet' }

      # For Claims
      cooperative_ids_from_targets = Cooperative.where(geo_region_id: @region).pluck(:id)
      allowed_cooperative_ids = cooperative_ids_from_targets.uniq

      @process_claims = Claims::ProcessClaim.agent_coop_claims(@selected_fiscal_year, allowed_cooperative_ids)
      @lppi_batches = GroupRemit.lppi_group_remits(@agreements)
      @lppi_agent_sf = Treasury::CashierEntry.compute_lppi_agent_sf(@agreements, @selected_year)

      @agent_gyrt_agreements = Agreement.gyrts.where(agent: @agent)

      @gyrt_total_premium = Treasury::CashierEntry.total_gyrt_premium_new(@agreements, @selected_year) + Treasury::CashierEntry.total_gyrt_premium_old(@agreements, @selected_year)
      @gyrt_total_agent_sf = Treasury::CashierEntry.compute_gyrt_agent_sf(@agreements, @selected_year)


      @total_computed_agent_sf = @lppi_agent_sf + @gyrt_total_agent_sf

      @total_old_process = Treasury::CashierEntry.total_old_process(@agreements, @selected_year)
      @total_old_premium = Treasury::CashierEntry.total_premium_old(@agreements, @selected_year)

      @for_underwriting_count = GroupRemit.for_underwriting_process(@agreements, @selected_year)

      @total_life_collection_receipts = Treasury::CashierEntry.total_life_collection_receipts(@agreements, @selected_year)
      @total_invoices = LifeInvoiceRequest.agent_invoices_count(@agreements, @selected_year)
      @for_receipts = Treasury::CashierEntry.total_life_collection_receipts_pending(@agreements, @selected_year.to_i)
      @pending_agent_com = Treasury::CashierEntry.pending_agent_com(@agreements, @selected_year.to_i)

      # SII
      @sii_total_premium = Treasury::CashierEntry.total_sii_premium_old(@agreements, @selected_year) + Treasury::CashierEntry.total_sii_premium_new(@agreements, @selected_year)
      # Gbliss
      @gbliss_total_premium = Treasury::CashierEntry.total_gbliss_premium_old(@agreements, @selected_year) + Treasury::CashierEntry.total_gbliss_premium_new(@agreements, @selected_year)

      # SIP
      @sip_total_premium = Treasury::CashierEntry.total_sip_premium_old(@agreements, @selected_year) + Treasury::CashierEntry.total_sip_premium_new(@agreements, @selected_year)
      
      # KOOPAMILYA
      @koopamilya_total_premium = Treasury::CashierEntry.total_koopamilya_premium_old(@agreements, @selected_year) + Treasury::CashierEntry.total_koopamilya_premium_new(@agreements, @selected_year)
      
      # YES 
      @yes_total_premium = Treasury::CashierEntry.total_yes_premium_old(@agreements, @selected_year) + Treasury::CashierEntry.total_yes_premium_new(@agreements, @selected_year)

      @lppi_total_premium = Treasury::CashierEntry.total_lppi_premium_old(@agreements, @selected_year) + Treasury::CashierEntry.total_lppi_premium_new(@agreements, @selected_year)
      @total_gross_premium = @total_old_premium + @total_life_collection_receipts.sum(:amount)
      # binding.irb



      @sorted_plans = @full_plans_data.sort_by do |plan_name, count|
        premium_value = case plan_name
                        when 'LOAN PAYMENT PROTECTION INSURANCE'
                          @lppi_total_premium
                        when 'GROUP YEARLY RENEWABLE TERM'
                          @gyrt_total_premium
                        when 'SAVINGS INCENTIVE INSURANCE'
                          @sii_total_premium
                        when "GROUP BASIC LIFE INSURANCE SECURITY SYSTEM"
                          @gbliss_total_premium
                        when "STUDENT INSURANCE PLAN"
                          @sip_total_premium 
                        when "KOOPAMILYA"
                          @koopamilya_total_premium
                        when "YOUTH ELDERLY SHIELD"
                          @yes_total_premium
                        else
                          0
                        end

        # If there's no premium, treat as the lowest value
        premium_value.zero? ? Float::INFINITY : -premium_value
      end

      render :index
    else
      raise ActionController::RoutingError.new('Forbidden')
    end
  end

  def update_selected_year
    session[:selected_year] = params[:selected_year] if params[:selected_year].present?

    render json: { message: 'Session updated', selected_year: session[:selected_year] }
  end

  def actuarial
    @claim_reinsurance = Claims::ClaimReinsurance.where(status: 0)
    render :index
  end

  def claims
    @user_levels = current_user.user_levels.where(active: 1) if current_user

    # @for_evaluation = Claims::ProcessClaim.for_team(current_user.userable.team).where(claim_route: get_route_evaluators) if current_user.userable.employee_team.nil?


    # @coop_messages = Claims::ClaimRemark.where(coop: 1)
    if params[:fy].present?
      @fiscal_year = FiscalYear.find(params[:fy])
    else
      @fiscal_year = FiscalYear.find_by('start_date <= ? AND end_date >= ?', Date.today, Date.today)
    end
    if @fiscal_year.present?
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
                                            # .where(date_file: @fiscal_year.start_date..@fiscal_year.end_date, branches: { id: @my_branch.id })
                                            .where(date_file: @fiscal_year.start_date..@fiscal_year.end_date, branches: { territory_id: @my_branch.territory&.id })
    elsif params[:o].present?
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
                                            # .where(branches: { territory_id: @my_branch.territory.id })
                                            .where(branches: { id: @my_branch.id })
    else
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
                                            # .where(date_file: Time.current.beginning_of_year..Time.current.end_of_year, branches: { id: @my_branch.id })
                                            .where(date_file: Time.current.beginning_of_year..Time.current.end_of_year, branches: { territory_id: @my_branch.territory&.id })
    end
    # @process_claims = Claims::ProcessClaim.for_team(current_user.userable.team)
    @for_evaluation = Claims::ProcessClaim.joins(:claim_approvers).where(claim_route: :evaluator_review,claim_approvers: { user: current_user } )
    # case @claims_user_authority_level.name
    # when 'Claims Evaluator'
    #   current_teams = current_user.userable.teams
    #   @for_evaluation = Claims::ProcessClaim.where(claim_route: 4, user_id: current_teams.includes(employees: :user).pluck('users.id'))
    # else
    #   @for_evaluation = Claims::ProcessClaim.where(user: current_user, claim_route: 3)
    # end
    @claim_reinsurances = Claims::ClaimReinsurance.all
    @claims_fund = Claims::CfAccount.all
    @cf_availments = Claims::CfAvailment.all
    @cf_replenishes = Claims::CfReplenish.all
    render :index
  end

  def life_ops_head
    @process_coverages = ProcessCoverage.get_received_per_territories

  end

  def csa
    @user_levels = current_user.user_levels.where(active: 1) if current_user
    @fiscal_year = FiscalYear.find(params[:fy]) if params[:fy].present?
    if @fiscal_year.present?
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
                                            # .where(date_file: @fiscal_year.start_date..@fiscal_year.end_date, branches: { id: @my_branch.id })
                                            .where(date_file: Time.current.beginning_of_year..Time.current.end_of_year, branches: { territory_id: @my_branch.territory&.id })
    elsif params[:o].present?
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
                                            .where(branches: { id: @my_branch.id })
    else
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
                                            # .where(date_file: Time.current.beginning_of_year..Time.current.end_of_year, branches: { id: @my_branch.id })
                                            .where(date_file: Time.current.beginning_of_year..Time.current.end_of_year, branches: { territory_id: @my_branch.territory&.id })
    end
    render :index
  end

  def coop
    # @coop_members = if !current_user.head?
    @coop_members = if !current_user.userable.admin?
                      @my_coop.coop_members.where(coop_branch: current_user.userable.coop_branch)
                    else
                      @my_coop.coop_members
                    end

    @notifications = @my_coop.notifications
    @coop_messages = Claims::ClaimRemark.joins(process_claim: :cooperative).where(coop: true, cooperatives: { id: @my_coop.id })
    @process_claims = Claims::ProcessClaim.where(cooperative: @my_coop)
    @coverage_notifications = @my_coop.coverage_notifications
    @coop_group_remits = @my_coop.group_remits
    @pending_lppi = LoanInsurance::Batch.get_pending_lppi(@coop_group_remits)
    @pending_gyrt = Batch.get_pending_gyrt(@coop_group_remits)

    @long_term_batches = LoanInsurance::Batch.get_long_term_loan(@coop_group_remits)

    @group_remits_pending = @my_coop.group_remits.where(status: :pending)


    # for graphs
    @age_bracket = [
      ['18-65', @my_coop.get_age_demo('regular')],
      ['66-70', @my_coop.get_age_demo('66')],
      ['71-75', @my_coop.get_age_demo('71')],
      ['76-80', @my_coop.get_age_demo('76')],
      ['81-85', @my_coop.get_age_demo('81')]
    ]

    @gender_counts = [
      ['Male', @my_coop.coop_members.includes(:member).where(member: { gender: ['Male', 'MALE', 'M'] }).count],
      ['Female', @my_coop.coop_members.includes(:member).where(member: { gender: ['Female', 'FEMALE', 'F'] }).count],
      ['Other', @my_coop.coop_members.includes(:member).where(member: { gender: ['-', nil] }).count]
    ]
    render :index
  end

  def treasury
    # Filter by employee_id to match the detailed view filtering logic
    encoded_ors = if current_user.head?
                    Treasury::CashierEntry.all
                  else
                    Treasury::CashierEntry.where(employee_id: current_user.userable.id)
                  end

    encoded_checks = Treasury::BusinessCheck.where(employee: current_user.userable)

    # life insurance
    # Fix: Apply both employee and branch filtering to match search logic
    life_ors = if current_user.head?
                 Treasury::CashierEntry.life
               else
                 Treasury::CashierEntry.life
                                       .where(employee_id: current_user.userable.id)
                                       .where(branch: current_user.userable.branch)
               end
    @or_without_pr = life_ors.without_receipts.posted # Keep only those without payment_receipts
    @for_ors_mis = LifeInvoiceRequest.for_invoice_remittances(current_user.userable)
    @for_business_checks = Accounting::Check.approved.posted.life.where(claimable: false)
    @for_debit_advice = Accounting::DebitAdvice.approved.life.pending_payout

    # Filter payment receipts by employee
    @payment_receipts = if current_user.head?
                          PaymentReceipt.life
                        else
                          PaymentReceipt.life.where(creator: current_user)
                        end

    @encoded_ors = encoded_ors.life
    @posted_ors = @encoded_ors.posted
    @cancelled_ors = @encoded_ors.cancelled
    @pending_ors = @encoded_ors.pending
    @checks = encoded_checks
    @pending_checks = encoded_checks.pending
    @issued_checks = encoded_checks.issued
    @cancelled_checks = encoded_checks.cancelled
    @debit_advices = Accounting::DebitAdvice.life.where.not(status: :for_approval)
    @posted_da = @debit_advices.posted
    @pending_da = @debit_advices.pending
    @cancelled_da = @debit_advices.cancelled

    # non life insurance
    # Fix: Apply both employee and branch filtering to match search logic
    nonlife_ors = if current_user.head?
                    Treasury::CashierEntry.nonlife
                  else
                    Treasury::CashierEntry.nonlife
                                          .where(employee_id: current_user.userable.id)
                                          .where(branch: current_user.userable.branch)
                  end
    @nl_or_without_pr = nonlife_ors.without_receipts.posted # Keep only those without payment_receipts
    @nonlife_requests = Nonlife::InvoiceRequest.for_invoice

    # Filter nonlife payment receipts by employee
    @nl_payment_receipts = if current_user.head?
                             PaymentReceipt.nonlife
                           else
                             PaymentReceipt.nonlife.where(creator: current_user)
                           end

    # Fix: Use properly filtered nonlife_ors instead of general encoded_ors
    @nl_encoded_ors = nonlife_ors
    @nl_posted_ors = @nl_encoded_ors.posted
    @nl_cancelled_ors = @nl_encoded_ors.cancelled
    @nl_pending_ors = @nl_encoded_ors.pending
    @nl_for_business_checks = Accounting::Check.approved.posted.nonlife.where(claimable: false)
    @nl_for_debit_advice = Accounting::DebitAdvice.approved.nonlife.pending_payout
    @nl_checks = encoded_checks.joins(:voucher).where(voucher: {product_category: :nonlife})
    @nl_pending_checks = @nl_checks.pending
    @nl_issued_checks = @nl_checks.issued
    @nl_cancelled_checks = @nl_checks.cancelled
    @nl_debit_advices = Accounting::DebitAdvice.nonlife.where.not(status: :for_approval)
    @nl_posted_da = @nl_debit_advices.posted
    @nl_pending_da = @nl_debit_advices.pending
    @nl_cancelled_da = @nl_debit_advices.cancelled

    render :index
  end

  def mis
    @encoded = GroupRemit.mis_entries(current_user.id)
    @all_transmittals = Transmittal.all
    @not_encoded = Treasury::CashierEntry.for_mis_encoding
    @transmitted = current_user.transmittals
    @untransmitted_invoices = GroupRemit.mis_entries(current_user.id).untransmitted
    @lppi_encoded = LoanInsurance::Batch.get_lppi_batches_count(current_user.id)
    @gyrt_encoded = Batch.get_gyrt_encoded(current_user.id)
    @returned_to_mis = GroupRemit.includes(process_coverage: :process_remarks).where(process_remarks: { status: :returned_to_mis }).where(status: :pending).where(process_coverage: { branch: current_user.userable.branch.territory.branches })
    @returned = @returned_to_mis
    # @corrected = LoanInsurance::Batch.corrected_batches
    # @for_correction = LoanInsurance::Batch.get_for_corrected_batches(@corrected)
    @corrected2 = GroupRemit.remittance_with_corrected_lppi
    @for_correction2 = GroupRemit.remittance_with_for_correction_lppi

    @lppi_corrections = LoanInsurance::Batch.joins(:batch_remarks).where(creator_id: current_user, batch_remarks: { status: 7 })
    if params[:search].present?
      if params[:type] == "returned_to_mis"
        @returned_to_mis =  @returned_to_mis.pagy_search(params[:search])
        @pagy_returned, @returned = pagy_meilisearch(@returned_to_mis, limit: 10)
      else
        @for_correction2 = @for_correction2.where('group_remits.official_receipt LIKE :q OR group_remits.name LIKE :q OR cooperatives.name LIKE :q', q: "%#{params[:search]}%")
      end
    end

    respond_to do |format|
      format.html { render :index }
      format.turbo_stream
    end

  end

  def branch_head
    @user_levels = current_user.user_levels.where(active: 1) if current_user

    # UNDERWRITING
    teams = EmployeeTeam.where(employee: current_user.userable).pluck(:team_id)

    @overall_coverages = ProcessCoverage.where(branch: current_user.userable.branch)
    @approved_coverages = @overall_coverages.where(status: :approved)
    @denied_coverages = @overall_coverages.where(status: :denied)
    @on_process_coverages = @overall_coverages.where(status: :for_process)

    @process_coverages_x = ProcessCoverage.received_team_process_coverages(current_user)
    @for_process_coverages = @process_coverages_x.where(status: :for_process)
    @approved_process_coverages = @process_coverages_x.where(status: :approved)
    @request_reprocess_coverages = ProcessCoverage.branch_for_reprocess_approval(current_user)
    @reassess_coverages = @process_coverages_x.where(status: :reassess)
    @denied_process_coverages = @process_coverages_x.where(status: :denied)
    @for_approval_pcs = ProcessCoverage.team_pc_for_approval(teams, current_user)

    @coverages_total_processed = ProcessCoverage.where(status: [:approved, :denied, :reprocess])

    # CLAIMS

    @fiscal_year = FiscalYear.find(params[:fy]) if params[:fy].present?
    if @fiscal_year.present?
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
                                            # .where(date_file: @fiscal_year.start_date..@fiscal_year.end_date, branches: { id: @my_branch.id })
                                            .where(date_file: @fiscal_year.start_date..@fiscal_year.end_date, branches: { territory_id: @my_branch.territory.id })
    elsif params[:o].present?
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
                                            .where(branches: { id: @my_branch.id })
    else
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
                                            .where(date_file: Time.current.beginning_of_year..Time.current.end_of_year, branches: { territory_id: @my_branch.territory.id })
    end
    @for_evaluation = Claims::ProcessClaim.joins(:claim_approvers).where(claim_route: :evaluator_review,claim_approvers: { user: current_user } )
    render :index
  end

  def accounting
    service = AccountingDashboardService.new(params, current_user, :life)
    nonlife_service = AccountingDashboardService.new(params, current_user, :nonlife)

    @requests = service.requests
    @vouchers = service.vouchers
    @nonlife_vouchers = nonlife_service.vouchers

    render :index
  end

  def coso
    @territory =  @my_branch.territory
    @user_levels = current_user.user_levels.where(active: 1) if current_user
    if params[:fy].present?
      @fiscal_year = FiscalYear.find(params[:fy])
    else
      @fiscal_year = FiscalYear.find_by('start_date <= ? AND end_date >= ?', Date.today, Date.today)
    end
    # UNDERWRITING
    @process_coverages = ProcessCoverage.includes(group_remit: { agreement: { team: { branch: :territory }}}).where(territory: { id: current_user.userable.branch.territory.id })#.where.not(group_remit: { gross_premium: nil })
    @received_process_coverages = ProcessCoverage.get_received_per_territories(current_user)
    @for_approval_pcs = ProcessCoverage.includes(:group_remit).where(status: :for_vp_approval)
    # @approved_pcs = ProcessCoverage.includes(group_remit: { agreement: { team: { branch: :territory }}}).where(status: :approved).where(territory: { id: current_user.userable.branch.territory.id })
    @approved_pcs = ProcessCoverage.get_approved_per_territories(current_user)
    # @denied_pcs = ProcessCoverage.includes(group_remit: { agreement: { team: { branch: :territory }}}).where(status: :denied).where(territory: { id: current_user.userable.branch.territory.id })
    @denied_pcs = ProcessCoverage.get_denied_per_territories(current_user)
    @pending_pcs = ProcessCoverage.includes(:group_remit).where(status: [:pending, :for_head_approval, :for_vp_approval])
    if @territory.id == 3
      @for_coso_approval = ProcessCoverage.includes(group_remit: { agreement: { team: { branch: :territory }}}).where(status: :for_vp_approval).where(territory: { id: current_user.userable.branch.territory.id })
    else
      @for_coso_approval = ProcessCoverage.includes(group_remit: { agreement: { team: { branch: :territory }}}).where(status: [:for_head_approval, :for_vp_approval]).where(territory: { id: current_user.userable.branch.territory.id })
    end

    @request_reprocess_coverages = ProcessCoverage.territory_for_reprocess_approval(current_user)

    @cf_availments = Claims::CfAvailment.all
    @cf_replenishes = Claims::CfReplenish.all

    @cooperatives = Cooperative.joins(geo_region: :branch)
    .where(branches: { territory: @territory })

    @agreements = Agreement.joins(geo_region: :branch)
    .where(branches: { territory: @territory })

    @lppi_agreements = @agreements.lppis.per_territory(current_user)
    @gyrt_agreements = @agreements.gyrts.per_territory(current_user)
    @other_agreements = @agreements.where.not(id: @lppi_agreements.or(@gyrt_agreements)).per_territory(current_user)

    @total_gross_premium = @process_coverages.sum(:gross_premium)
    @total_approved_gross_premium = @approved_pcs.sum(:gross_premium)
    @total_denied_gross_premium = @denied_pcs.sum(:gross_premium)
    @total_pending_gross_premium = @pending_pcs.sum(:gross_premium)

    # @total_gross_premium = @process_coverages.to_a.sum { |pc| pc.group_remit.gross_premium }
    # @total_approved_gross_premium = @approved_pcs.to_a.sum { |pc| pc.group_remit.gross_premium }
    # @total_denied_gross_premium = @denied_pcs.to_a.sum { |pc| pc.group_remit.gross_premium }
    # @total_pending_gross_premium = @pending_pcs.to_a.sum { |pc| pc.group_remit.gross_premium }

    # CLAIMS

    if @fiscal_year.present?
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
      .where(date_file: @fiscal_year.start_date..@fiscal_year.end_date, branches: { territory: @territory })
    elsif params[:o].present?
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
      .where(branches: { territory: @my_branch.territory })
    else
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
      .where(date_file: Time.current.beginning_of_year..Time.current.end_of_year, branches: { territory: @territory })
    end
    # @pc = Claims::ProcessClaim.all
    # @for_evaluation = @pc.joins(:claim_approvers).where(claim_route: :evaluation_coso, claim_approvers: { user: current_user })
    render :index
  end

  def sales_marketing
    @territory =  @my_branch.territory

    @cooperatives = Cooperative.joins(geo_region: :branch)
    .where(branches: { territory: @territory })

    @agreements = Agreement.joins(geo_region: :branch)
    .where(branches: { territory: @territory })
    # UNDERWRITING
    @process_coverages = ProcessCoverage.includes(group_remit: { agreement: { team: { branch: :territory }}}).where(territory: { id: current_user.userable.branch.territory.id })
    @received_process_coverages = ProcessCoverage.get_received_per_territories(current_user)
    @approved_pcs = ProcessCoverage.get_approved_per_territories(current_user)
    @denied_pcs = ProcessCoverage.get_denied_per_territories(current_user)
    @pending_pcs = ProcessCoverage.includes(:group_remit).where(status: [:pending, :for_head_approval, :for_vp_approval])
    @for_coso_approval = ProcessCoverage.includes(group_remit: { agreement: { team: { branch: :territory }}}).where(status: :for_vp_approval).where(territory: { id: current_user.userable.branch.territory.id })
    # CLAIMS
    if params[:fy].present?
      @fiscal_year = FiscalYear.find(params[:fy])
    else
      @fiscal_year = FiscalYear.find_by('start_date <= ? AND end_date >= ?', Date.today, Date.today)
    end
    if @fiscal_year.present?
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
      .where(date_file: @fiscal_year.start_date..@fiscal_year.end_date, branches: { territory: @territory })
    elsif params[:o].present?
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
      .where(branches: { territory: @my_branch.territory })
    else
      @process_claims = Claims::ProcessClaim.joins(geo_region: :branch)
      .where(date_file: Time.current.beginning_of_year..Time.current.end_of_year, branches: { territory: @territory })
    end
    # @pc = Claims::ProcessClaim.all
    # @for_evaluation = @pc.joins(:claim_approvers).where(claim_route: :evaluation_coso, claim_approvers: { user: current_user })

    render :index
  end

  def admin_marketing
    @cooperatives = Cooperative.all
    @teams = current_user.userable.teams
    # @agreements = current_user.userable.team&.agreements&.distinct(:plan) unless @team.nil?
    @agreements = Agreement.includes(:emp_agreements).where(emp_agreements: { team: @teams })
    @lppi_agreements = @agreements&.includes(:plan)&.where(plan: { acronym: 'LPPI' })
    @gyrt_agreements = @agreements&.includes(:plan)&.references(:plans)&.where('plans.acronym LIKE ?', '%GYRT%')
    @no_agreements = Treasury::CashierEntry.where(agreement: nil).where.not(plan: nil)
    @agreement_request = AgreementRequest.all

    render :index
  end

  def assign_branch
    @process_coverages_without_branch = ProcessCoverage.without_branch
  end

  def prod_report
    if params[:date_from].present? && params[:date_to].present?
      @date_from = Date.strptime(params[:date_from], "%m-%d-%Y")
      @date_to = Date.strptime(params[:date_to], "%m-%d-%Y")
      if params[:emp_id].present?
        case params[:emp_id]
        when '0' then
          @emp = 'PROCESS COVERAGES'
          @process_coverages = ProcessCoverage.get_reports(params[:process_type].to_i, @date_from, @date_to, current_user)
        else
          @emp = Employee.find(params[:emp_id])
          @process_coverages = @emp.get_process_coverages(params[:process_type].to_i, @date_from, @date_to)
        end
      else
        if current_user.life_ops_head? || current_user.senior_officer?
          @process_coverages = ProcessCoverage.includes(group_remit: { agreement: { team: { branch: :territory }}})
                              .where(created_at: @date_from..@date_to, territory: { id: current_user.userable.branch.territory.id })
        elsif current_user.head? || current_user.branch_head?
          @process_coverages = ProcessCoverage.includes(group_remit: { agreement: { team: { branch: :territory }}})
                              .where(created_at: @date_from..@date_to, branch_id: current_user.userable.branch.id)
        else
          @process_coverages = ProcessCoverage.includes(group_remit: { agreement: { team: { branch: :territory }}})
                              .where(created_at: @date_from..@date_to, processor: current_user.userable)
        end
      end

      # if params[:to_csv].present?
      #   Reports::UndProcessedCsvJob.perform_async(current_user.userable.id, @date_from, @date_to, params[:process_type].to_i, current_user.id)
      # end
      @pagy, @pagy_pc = pagy(@process_coverages, limit: 50, page_param: :pcs, link_extra: 'data-turbo-frame="pagination"')
    end

    respond_to do |format|
      format.html
      format.csv {
        return redirect_to prod_report_dashboards_path, alert: 'No records found.' unless @process_coverages.present?
        if @emp.is_a? String
          Reports::UndProcessedCsvJob.perform_async(current_user.userable.id, @date_from.to_s, @date_to.to_s, params[:process_type].to_i, current_user.id, true)
        else
          Reports::UndProcessedCsvJob.perform_async(current_user.userable.id, @date_from.to_s, @date_to.to_s, params[:process_type].to_i, current_user.id)
        end

        redirect_to request.referrer, notice: "Report generation started. You'll be notified when it's ready."
      }
    end
  end

  def und_inventory
    respond_to do |format|
      format.csv {
        Reports::UndInventoryCsvJob.perform_async(current_user.id)

        redirect_to process_coverages_path, notice: "Report generation started. You'll be notified when it's ready."
      }
    end
  end

  def or_report
    branch = case current_user.rank
    when ['analyst', 'head', 'branch_head'] then current_user.userable.branch.id
    when ['life_ops_head', 'senior_officer'] then current_user.userable.branch.territory.branches.pluck(:id)
    end
    
    # Eager load all associations that the coop method might access
    @cashier_entries = Treasury::CashierEntry
      .includes(
        :plan,
        :agent,
        :agreement,
        :entriable,
        :invoice_request_tracker,
        agreement: :cooperative,
        entriable: [:agreements, :cooperative]
      )
      .by_branch(branch)
      .order(or_date: :desc)

    @pagy, @pagy_entries = pagy(@cashier_entries, limit: 20, page_param: :entries, link_extra: 'data-turbo-frame="entries"')

  end

  def prod_summary
    @collection_receipts = case current_user.rank
    when *['analyst', 'head', nil, 'branch_head'] then PaymentReceipt.by_branch(current_user.userable.branch).where(status: :posted)
    when *['senior_officer', 'life_ops_head'] then PaymentReceipt.by_territory(current_user).where(status: :posted)
    end

    @collection_receipts = PaymentReceipt.by_territory(current_user).where(status: :posted) if current_user.userable.department_id == 32

    @collection_receipts = PaymentReceipt.all if current_user.admin?
    if params[:date_from].present? && params[:date_to].present?
      @date_from = Date.strptime(params[:date_from], '%m-%d-%Y')
      @date_to = Date.strptime(params[:date_to], '%m-%d-%Y')
      
      @collection_receipts = @collection_receipts.where(receipt_date: @date_from..@date_to)
    end

    # Add Meilisearch functionality
    if params[:search].present?
      search_term = params[:search]
      search_options = {}
      
      # Add filters based on current user's scope
      case current_user.rank
      when *['analyst', 'head', nil, 'branch_head']
        search_options[:filter] = "branch_id = #{current_user.userable.branch.id}"
      when *['senior_officer', 'life_ops_head']
        branch_ids = current_user.userable.branch.territory.branches.pluck(:id)
        search_options[:filter] = "branch_id IN [#{branch_ids.join(', ')}]"
      end
      
      # Add date filters if present
      if @date_from.present? && @date_to.present?
        date_filter = "receipt_date >= #{@date_from.to_time.to_i} AND receipt_date <= #{@date_to.to_time.to_i}"
        search_options[:filter] = search_options[:filter].present? ? "#{search_options[:filter]} AND #{date_filter}" : date_filter
      end
      
      begin
        @collection_receipts = PaymentReceipt.pagy_search(search_term, search_options)
        @pagy, @pagy_receipts = pagy_meilisearch(@collection_receipts, limit: 20, page_param: :receipts, link_extra: 'data-turbo-frame="receipts"')
        @is_meilisearch = true
      rescue => e
        Rails.logger.error "Meilisearch error in prod_summary: #{e.message}"
        # Fallback to regular search if Meilisearch fails
        @collection_receipts = @collection_receipts.where("receipt_no LIKE ? OR payor LIKE ? OR particulars LIKE ?", 
                                                        "%#{search_term}%", "%#{search_term}%", "%#{search_term}%")
        @pagy, @pagy_receipts = pagy(@collection_receipts, limit: 20, page_param: :receipts, link_extra: 'data-turbo-frame="receipts"')
        @is_meilisearch = false
      end
    else
      @pagy, @pagy_receipts = pagy(@collection_receipts, limit: 20, page_param: :receipts, link_extra: 'data-turbo-frame="receipts"')
      @is_meilisearch = false
    end

    # Sort the results - handle both Meilisearch arrays and ActiveRecord relations
    if @is_meilisearch
      # For Meilisearch results (Array), sort in Ruby
      @pagy_receipts = @pagy_receipts.sort_by { |receipt| [receipt.branch_id, receipt.receipt_no] }
    else
      # For ActiveRecord relations, sort in database
      @pagy_receipts = @pagy_receipts.order(:branch_id, :receipt_no)
    end

    # @cashier_entries = Treasury::CashierEntry.commisionable

    # @per_marketing = @cashier_entries.includes(:agent).order('agents.last_name').group_by(&:agent).to_a
    # @per_plan = @cashier_entries.group_by(&:particulars).to_a
    # @pagy_per_marketing, @filtered_pm = pagy_array(@per_marketing, items: 10, page_param: :agents, link_extra: 'data-turbo-frame="pagy_pm"')
    # @pagy_per_plan, @filtered_pp = pagy_array(@per_plan, items: 10, page_param: :plans, link_extra: 'data-turbo-frame="pagy_plan"')

    respond_to do |format|
      format.html
      format.csv { send_data @collection_receipts.to_csv, filename: "collection-receipts-#{@date_from}to#{@date_to}.csv" }
    end
  end


  def download_csv
    # @cashier_entries = Treasury::CashierEntry.where(id: params[:cashier_entries])
    @branch = Branch.find(params[:branch]) if params[:branch].present? and params[:branch] != 'all'

    @remittances = case true
    when current_user.is_treasurer? then Treasury::CashierEntry.for_branch_filtered(@branch, @date_from, @date_to)
    when current_user.is_und? then GroupRemit.includes(agreement: :plan).where(or_date: @date_from..@date_to)
                   end

    if @remittances.nil? || @remittances.empty?
      redirect_back fallback_location: or_report_dashboards_path, alert: 'No record(s) found.'
    else
      @title = "#{@branch&.name} - #{params[:date_from]} to #{params[:date_to]} Production Report"
      or_csv(@remittances, @title)
      # redirect_to prod_report_process_coverages_path, notice: "Report Downloading"
    end
  end


  def migration
    @lppi_coverages = LoanInsurance::Batch.where.not(old_cov_code: nil)
    @group_remits = GroupRemit.where(id: @lppi_coverages.select(:group_remit_id))
  end

end
