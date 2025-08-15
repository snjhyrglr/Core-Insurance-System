class ProcessCoveragesController < ApplicationController
  include CsvGenerator

  before_action :authenticate_user!
  before_action :check_emp_department, except: :modal_remarks
  before_action :set_process_coverage,
  only: %i[ show edit update destroy approve_batch deny_batch pending_batch revert_batch pdf set_premium_batch update_batch_prem transfer_to_md update_batch_cov adjust_lppi_cov refund psheet set_processor set_processor refund_form approve deny reprocess letters branch_transfer transfer_form recompute submit_for_invoice]

  def reindex
    ProcessCoverage.reindex!

    redirect_to process_coverages_path, notice: "Process Coverages reindexed."
  end

  def submit_for_invoice
    @process_coverage.create_invoice_request

    redirect_to @process_coverage, notice: "Process Coverage is for Invoicing."
  end

  def transfer_form

  end

  def branch_transfer
    @branch = Branch.find(params[:process_coverage][:branch])

    if @process_coverage.update(branch: @branch)
      redirect_to @process_coverage, notice: "Remittance Transferred to #{@branch.name}."
    end
  end

  def search
    @title = params[:title]
    @process_coverages = ProcessCoverage.where(id: params[:pc_ids])


    @pagy_pc, @filtered_pc = pagy(@process_coverages, items: 5, page_param: :process_coverage, link_extra: 'data-turbo-frame="cov_list_pagination"')
  end


  # GET /process_coverages
  def index
    @arel_pcs = ProcessCoverage.arel_table
    if current_user.rank == "senior_officer"
      @process_coverages_x = ProcessCoverage.all
      @for_process_coverages = ProcessCoverage.where(status: :for_process)
      @approved_process_coverages = ProcessCoverage.where(status: :approved)
      @reprocess_coverages = ProcessCoverage.where(status: :reprocess)
      @reassess_coverages = ProcessCoverage.where(status: :reassess)
      @denied_process_coverages = ProcessCoverage.where(status: :denied)

      @coverages_total_processed = ProcessCoverage.where(status: [:approved, :denied, :reprocess])
      @pc_table_index = ProcessCoverage.all_territory_received(current_user)

      # if params[:search].present?
      #   @process_coverages = @process_coverages_x
      #   .joins(:group_remit)
      #   .joins(group_remit: { agreement: [:cooperative, :agent, :plan] }) # 👈 Include :plan
      #   .where("group_remits.name LIKE :search OR group_remits.description LIKE :search OR agreements.moa_no LIKE :search OR cooperatives.name LIKE :search OR agreements.description LIKE :search OR plans.name LIKE :search OR plans.acronym LIKE :search OR cooperatives.acronym LIKE :search OR group_remits.official_receipt LIKE :search OR agents.first_name LIKE :search OR agents.last_name LIKE :search",
      #          search: "%#{params[:search]}%")
      # else
      #   @process_coverages = @process_coverages_x
      # end

      if params[:search].present?
        # For life_ops_head, use territory-based filtering with MeiliSearch
        @process_coverages = ProcessCoverage.pagy_search(params[:search],
          filter: "territory_id = #{current_user.userable.branch.territory.id}")
      else
        @process_coverages = @pc_table_index
      end

      if params[:emp_id].present?
        date_from = Date.strptime(params[:date_from], "%m-%d-%Y")
        date_to = Date.strptime(params[:date_to], "%m-%d-%Y")
        @process_coverages = @process_coverages_x.where(processor_id: params[:emp_id], status: :for_process, created_at: date_from..date_to)
      end

      if params[:status].present?
        @process_coverages = @process_coverages_x.where(status: params[:status])
      end

    elsif current_user.rank == "head"
      # teams = EmployeeTeam.where(employee: current_user.userable).pluck(:team_id)
      teams = Employee.where(branch: current_user.userable.branch)

      @overall_coverages = ProcessCoverage.where(branch: current_user.userable.branch)
      @approved_coverages = @overall_coverages.where(status: :approved)
      @denied_coverages = @overall_coverages.where(status: :denied)
      @on_process_coverages = @overall_coverages.where(status: :for_process)

      @process_coverages_x = ProcessCoverage.received_team_process_coverages(current_user)
      @for_process_coverages = @process_coverages_x.where(status: :for_process)
      @coop_coverages = @for_process_coverages.joins(:group_remit).where(group_remits: { mis_entry: 0 })
      @mis_coverages = @for_process_coverages.joins(:group_remit).where(group_remits: { mis_entry: 1 })
      # @approved_process_coverages = @process_coverages_x.where(status: :approved).order(process_date: :desc)
      @approved_process_coverages = ProcessCoverage.approved_branch_process_coverages(current_user)
      @request_reprocess_coverages = ProcessCoverage.branch_for_reprocess_approval(current_user)
      @reassess_coverages = @process_coverages_x.where(status: :reassess)
      # @denied_process_coverages = @process_coverages_x.where(status: :denied)
      @denied_process_coverages = ProcessCoverage.denied_branch_process_coverages(current_user)
      @for_approval_pcs = ProcessCoverage.team_pc_for_approval(teams, current_user)

      @coverages_total_processed = ProcessCoverage.where(status: [:approved, :denied, :reprocess])
      @group_remit_migrated = ProcessCoverage.where(group_remit: GroupRemit.migrated_group_remits)
      @pc_table_index = ProcessCoverage.selected_team_process_coverage(current_user)

      if params[:search].present?
        @process_coverages = ProcessCoverage.pagy_search(params[:search],
          filter: "branch_id = #{current_user.userable.branch.id}")
      else
        @process_coverages = @pc_table_index
      end

      if params[:emp_id].present?
        date_from = Date.strptime(params[:date_from], "%m-%d-%Y")
        date_to = Date.strptime(params[:date_to], "%m-%d-%Y")
        @process_coverages = @process_coverages_x.where(processor_id: params[:emp_id], status: params[:process_type], created_at: date_from..date_to)
      end

      if params[:status].present?
        @process_coverages = @process_coverages_x.where(status: params[:status])
      end

    elsif current_user.admin?
      teams = EmployeeTeam.all

      @overall_coverages = ProcessCoverage.where(team: teams)
      @approved_coverages = @overall_coverages.where(status: :approved)
      @denied_coverages = @overall_coverages.where(status: :denied)
      @on_process_coverages = @overall_coverages.where(status: :for_process)
      @process_coverages_x = ProcessCoverage.received_team_process_coverages(current_user)
      @for_process_coverages = @process_coverages_x.where(status: :for_process)
      @coop_coverages = @for_process_coverages.joins(:group_remit).where(group_remits: { mis_entry: 0 })
      @mis_coverages = @for_process_coverages.joins(:group_remit).where(group_remits: { mis_entry: 1 })
      @approved_process_coverages = @process_coverages_x.where(status: :approved)
      @request_reprocess_coverages = ProcessCoverage.branch_for_reprocess_approval(current_user)
      @reassess_coverages = @process_coverages_x.where(status: :reassess)
      @denied_process_coverages = @process_coverages_x.where(status: :denied)
      @for_approval_pcs = ProcessCoverage.team_pc_for_approval(teams, current_user)

      @other_members_pcs = @overall_coverages.where.not(processor: current_user.userable)

      @coverages_total_processed = ProcessCoverage.where(status: [:approved, :denied, :reprocess])
      @group_remit_migrated = GroupRemit.where(id: LoanInsurance::Batch.where.not(old_cov_code: nil).distinct.pluck(:group_remit_id))
      @pc_table_index = ProcessCoverage.selected_team_process_coverage(current_user)

      if params[:search].present?
        # For admin, use MeiliSearch without filters to search all process coverages
        @process_coverages = ProcessCoverage.pagy_search(params[:search])
      else
        @process_coverages = @pc_table_index
      end

      if params[:emp_id].present?
        date_from = Date.strptime(params[:date_from], "%m-%d-%Y")
        date_to = Date.strptime(params[:date_to], "%m-%d-%Y")
        @process_coverages = @process_coverages_x.where(processor_id: params[:emp_id], status: params[:process_type], created_at: date_from..date_to)
      end

      if params[:status].present?
        @process_coverages = @process_coverages_x.where(status: params[:status])
      end

    elsif current_user.analyst?
      teams = EmployeeTeam.where(employee: current_user.userable).pluck(:team_id)
      @process_coverages_team = ProcessCoverage.received_team_process_coverages(current_user)
      @self_process_coverages = ProcessCoverage.where(processor: current_user.userable)
      @for_process_coverages = @process_coverages_team
      @coop_coverages = @for_process_coverages.includes(:group_remit).where(group_remits: { mis_entry: 0 })
      @mis_coverages = @for_process_coverages.includes(:group_remit).where(group_remits: { mis_entry: 1 })
      @approved_process_coverages = ProcessCoverage.approved_process_coverage_analyst(current_user)
      @denied_process_coverages = ProcessCoverage.denied_process_coverage_analyst(current_user)
      @reprocess_coverages = @process_coverages_team.where(status: :reprocess)
      @reassess_coverages = @process_coverages_team.where(status: :reassess)
      @self_for_approvals_pcs = @self_process_coverages.where(status: [:for_head_approval, :for_vp_approval])
      @evaluated_process_coverages = @process_coverages_team.where(status: [:for_head_approval, :for_vp_approval])
      @pending_process_coverages = ProcessCoverage.with_pending_members_analyst(current_user)

      @selected_process_coverages = ProcessCoverage.for_process_analyst_coverages(current_user)

      @other_members_pcs = ProcessCoverage.other_members_selected(current_user)

      @group_remit_migrated = GroupRemit.where(id: LoanInsurance::Batch.where.not(old_cov_code: nil).distinct.pluck(:group_remit_id))

      @coverages_total_processed = ProcessCoverage.where(status: [:approved, :denied, :reprocess])

      @with_voucher_requests = @self_process_coverages.joins(:voucher_request)

      @process_coverages_x = @self_process_coverages

      @md_reviewed = 0
      md = User.find_by(rank: :medical_director)
      @for_md_review = 0
      @reviewed_batch = []
      @for_review_batch = []
      @lppi_batches = LoanInsurance::Batch.includes(:batch_remarks).includes(group_remit: :process_coverage).where(process_coverages: { team: [current_user.userable.teams] }, substandard: true, for_md: true).where(batch_remarks: { user: md.userable }).sort_by do |batch|
        if batch.batch_remarks.where(user: md.userable).count > 0
          @md_reviewed += 1
          @reviewed_batch << batch
        else
          @for_md_review += 1
          @for_review_batch << batch
        end
      end

      if params[:search].present?
        # For analysts, we need to search within their scope using MeiliSearch filters
        # Use processor_id filter to ensure only the analyst's process coverages are searched
        @process_coverages = ProcessCoverage.pagy_search(params[:search],
          filter: "processor_id = #{current_user.userable.id}")
      else
        @process_coverages = @process_coverages_x
      end

      if params[:emp_id].present?
        date_from = Date.strptime(params[:date_from], "%Y-%m-%d")
        date_to = Date.strptime(params[:date_to], "%Y-%m-%d")
        @process_coverages = @process_coverages_x.where(status: params[:process_type], created_at: params[:date_from]..params[:date_to])
      end

      if params[:status].present?
        @process_coverages = @process_coverages_x.where(status: params[:status])
      end

    elsif current_user.life_ops_head?
      teams = Employee.where(branch: current_user.userable.branch)

      @overall_coverages = ProcessCoverage.where(branch_id: current_user.userable.branch.territory.branches.pluck(:id))
      @approved_coverages = @overall_coverages.where(status: :approved)
      @denied_coverages = @overall_coverages.where(status: :denied)
      @on_process_coverages = @overall_coverages.where(status: :for_process)

      @process_coverages_x = ProcessCoverage.get_received_per_territories(current_user)
      @for_process_coverages = @process_coverages_x.where(status: :for_process)
      @coop_coverages = @for_process_coverages.joins(:group_remit).where(group_remits: { mis_entry: 0 })
      @mis_coverages = @for_process_coverages.joins(:group_remit).where(group_remits: { mis_entry: 1 })
      @approved_process_coverages = @process_coverages_x.where(status: :approved).order(process_date: :desc)
      @request_reprocess_coverages = ProcessCoverage.branch_for_reprocess_approval(current_user)
      @reassess_coverages = @process_coverages_x.where(status: :reassess)
      @denied_process_coverages = @process_coverages_x.where(status: :denied)
      @for_approval_pcs = ProcessCoverage.team_pc_for_approval(teams, current_user, true)

      @coverages_total_processed = ProcessCoverage.where(status: [:approved, :denied, :reprocess])
      @group_remit_migrated = ProcessCoverage.where(group_remit: GroupRemit.migrated_group_remits)
      @pc_table_index = ProcessCoverage.all_territory_received(current_user)

      if params[:search].present?
        # For life_ops_head, use territory-based filtering with MeiliSearch
        @process_coverages = ProcessCoverage.pagy_search(params[:search],
          filter: "territory_id = #{current_user.userable.branch.territory.id}")
      else
        @process_coverages = @pc_table_index
      end

      if params[:emp_id].present?
        date_from = Date.strptime(params[:date_from], "%m-%d-%Y")
        date_to = Date.strptime(params[:date_to], "%m-%d-%Y")
        @process_coverages = @process_coverages_x.where(processor_id: params[:emp_id], status: params[:process_type], created_at: date_from..date_to)
      end

      if params[:status].present?
        @process_coverages = @process_coverages_x.where(status: params[:status])
      end

    else
      @process_coverages_x = ProcessCoverage.all
    end

    # Analyst or Senior Officer logic
    if current_user.senior_officer? || current_user.head? || current_user.life_ops_head? || current_user.branch_head?
      @analysts_x = Employee.get_analysts(current_user)
      # @analysts = @analysts_x.joins(:emp_approver)
    end



    # @pagy_pc, @filtered_pc = pagy(
    #   @process_coverages
    #     .where.not(approver_id: nil)
    #     .order(status: :asc)
    #     .order(created_at: :desc),
    #   items: 5,
    #   page_param: :process_coverage,
    #   link_extra: 'data-turbo-frame="pro_cov_pagination"'
    # )
    if params[:search].present?
      @pagy_pc, @filtered_pc = pagy_meilisearch(@process_coverages, limit: 5, page_param: :process_coverage, link_extra: 'data-turbo-frame="pro_cov_pagination"')
      # @pagy_pc, @filtered_pc = pagy(@process_coverages, items: 5, page_param: :process_coverage, link_extra: 'data-turbo-frame="pro_cov_pagination"')
    else
      @pagy_pc, @filtered_pc = pagy(@process_coverages, items: 5, page_param: :process_coverage, link_extra: 'data-turbo-frame="pro_cov_pagination"')
    end

    @notifications = Notification.get_user_notifications(@current_date, current_user.userable.teams) unless current_user.senior_officer?

    @agents = Agent.territory_agents(current_user) if current_user.life_ops_head?
  end

  def substandard_batches
    @md_reviewed = 0
    @for_md_review = 0
    @reviewed_batches = []
    @for_review_batches = []
    @lppi_batches = LoanInsurance::Batch.includes(group_remit: :process_coverage).where(process_coverages: { team: current_user.userable.teams}, substandard: true, for_md: true).sort_by do |batch|
      md = User.find_by(rank: :medical_director)
      if batch.batch_remarks.where(user: md.userable).count > 0
        @md_reviewed += 1
        @reviewed_batches << batch
      else
        @for_md_review += 1
        @for_review_batches << batch
      end
    end

    case params[:type]
    when "md"
      @title = "For M.D. Review"
      @batches = @for_review_batches
    else
      @title = "M.D. Reviewed Coverages"
      @batches = @reviewed_batches
    end
  end

  def download
    pdf = Prawn::Document.new
    pdf.text "Hello World"
    send_data(pdf.render,
      filename: "hello.pdf",
      type: "application/pdf")
  end

  def gen_csv
  end

  def product_csv
    if params[:emp].present?
      @date_from = Date.strptime(params[:date_from], '%m-%d-%Y')
      @date_to = Date.strptime(params[:date_to], '%m-%d-%Y')
      case params[:emp_id]
      when '0' then
        @emp = 'PROCESS COVERAGES'
        @process_coverages = ProcessCoverage.get_reports(params[:process_type].to_i, @date_from, @date_to)
      else
        @emp = Employee.find(params[:emp_id])
        @process_coverages = @emp.get_process_coverages(params[:process_type].to_i, @date_from, @date_to)
      end
    else
      @process_coverages = ProcessCoverage.all
    end
    # date_from = Date.strptime(params[:date_from], "%m-%d-%Y")
    # date_to = Date.strptime(params[:date_to], "%m-%d-%Y")

    # case params[:emp_id]
    # when "0" then
    #   emp = "PROCESS COVERAGES"
    #   @process_coverages = ProcessCoverage.get_reports(params[:process_type].to_i, date_from, date_to)
    # else
    #   emp = Employee.find(params[:emp_id])
    #   @process_coverages = ProcessCoverage.where(processor_id: params[:emp_id], status: params[:process_type], created_at: date_from..date_to).order(:created_at)
    # end
    # @process_coverages = ProcessCoverage.where(id: params[:process_coverages])

    if @process_coverages.nil? || @process_coverages.empty?
      redirect_back fallback_location: process_coverages_path, alert: "No record(s) found."
    else
      # @process_coverages.to_csv
      @title = params[:emp].present? ?  "#{params[:emp]} - #{params[:date_from]} to #{params[:date_to]}" : "Underwriting Report as of #{Date.today}"
      generate_csv(@process_coverages, @title)
      # redirect_to prod_report_process_coverages_path, notice: "Report Downloading"
    end
  end

  def und
    @notifications = current_user.userable.notifications
    @process_coverages = ProcessCoverage.all
    @pagy_pc, @filtered_pc = pagy(@process_coverages, items: 5, page_param: :process_coverage, link_extra: 'data-turbo-frame="pro_cov_pagination"')
  end

  def set_processor
    @team = @process_coverage.group_remit.agreement.team
    @approver = @team.present? ? @team.get_approver : current_user.userable.get_approver

    respond_to do |format|
      if @process_coverage.processor.nil?
        @process_coverage.update(processor: current_user.userable, approver: @approver)
        # @process_coverage.update(processor: current_user.userable, approver: @process_coverage.group_remit.team.get_approver)
        format.html { redirect_to @process_coverage, notice: "Processor has been set." }
      else
        format.html { redirect_to @process_coverage }
      end
    end
  end


  def cov_list
    @current_date = params[:current_date]&.to_date || Date.today

    if params[:date_type] == "yearly"
      start_date = @current_date.beginning_of_year
      end_date = @current_date.end_of_year
    elsif params[:date_type] == "monthly"
      start_date = @current_date.beginning_of_month
      end_date = @current_date.end_of_month
    elsif params[:date_type] == "weekly"
      start_date = @current_date.beginning_of_week
      end_date = @current_date.end_of_week
    end

    @mis_entry = params[:mis_entry].present? ? params[:mis_entry].to_i : nil
    @title = params[:title]
    @cov_type = params[:cov_type]
    @date_type = params[:date_type]
    @process_coverages = ProcessCoverage.filter_cov_list(
      current_user,
      @cov_type,
      start_date,
      end_date,
      params[:encoded_by],
      @mis_entry
    )

    if params[:search].present?
      @process_coverages = @process_coverages.left_joins(group_remit: { agreement: [:cooperative, :plan, :agent] }).where(
        "process_coverages.id LIKE :q OR group_remits.name LIKE :q OR group_remits.description LIKE :q OR agreements.moa_no LIKE :q OR cooperatives.name LIKE :q OR agreements.description LIKE :q OR plans.name LIKE :q OR plans.acronym LIKE :q OR cooperatives.acronym LIKE :q OR group_remits.official_receipt LIKE :q OR agents.first_name LIKE :q OR agents.last_name LIKE :q",
        q: "%#{params[:search]}%"
      )
    end


    @pagy_pc, @filtered_pc = pagy(
      @process_coverages.order(created_at: :desc),
      items: 5,
      page_param: :process_coverage,
      link_extra: 'data-turbo-frame="cov_list_pagination"'
    )

    respond_to do |format|
      format.html
      format.turbo_stream
    end
  end


  def set_group_pc
    @process_coverages = ProcessCoverage.where(id: params[:p_ids])

    respond_to do |format|
      if @process_coverages.update(processor: current_user.userable)
        format.turbo_stream do
          render turbo_stream: turbo_stream.redirect_to(process_coverages_path), notice: "test"
        end
      end
    end
  end

  def update_batch_selected
    @pro_cov = ProcessCoverage.find_by(id: params[:p_id])
    ids = params[:b_ids]

    @type = params[:type]

    if ids.nil?
      redirect_to process_coverage_path(@pro_cov), alert: "Please select batch(es) to update!"
    else
      if @type.present?
        @batches = BatchDependent.where(id: ids)
      else
        @batches = @pro_cov.group_remit.batches.where(id: ids)
      end

      if params[:approve]
        @batches.update_all(insurance_status: :approved)
        @notif = "Selected Coverages Approved."
      elsif params[:deny]
        @batches.update_all(insurance_status: :denied)
        @notif = "Selected Coverages Denied."
      elsif params[:revert]
        @batches.update_all(insurance_status: :for_review)
        @notif = "Selected Coverages Reverted."
      elsif params[:pending]
        @batches.update_all(insurance_status: :pending)
        @notif = "Selected Coverages Reverted."
      end

    end
    # redirect_to @pro_cov, notice: @notif

    respond_to do |format|
      format.html { redirect_to @pro_cov, notice: @notif }
      format.turbo_stream if @pro_cov.group_remit.agreement.plan.acronym.upcase == "LPPI"
    end


  end

  # GET /process_coverages/1
  def show
    @page = params[:p_batch]
    @plan = @process_coverage.get_plan
    if ["LPPI","SII"].include?(@plan.acronym)
      @batches_o = @process_coverage.group_remit.batches

      if params[:search].present?
        @batches = case params[:search]
        when "regular_new" then @batches_o.where(age: 18..65, status: 0)
        when "regular_ren" then @batches_o.where(age: 18..65, status: [1,2,5])
        when "reinstatement" then @batches_o.where(status: 3)
        when "pending" then @batches_o.where(insurance_status: :pending)
        when "denied" then @batches_o.where(insurance_status: :denied)
        when "fr" then @batches_o.where(insurance_status: :for_review)
        when "app" then @batches_o.where(insurance_status: :approved)
        when "overage" then @batches_o.where(age: 66..)
        when "reconsider" then @batches_o.where(status: :for_reconsideration)
        when "substandard" then @batches_o.where(substandard: true)
        when "for_nml" then @batches_o.where(id: @process_coverage.group_remit.get_for_nmls)
        when "over" then @batches_o.where(payment_category: :over_payment)
        when "under" then @batches_o.where(payment_category: :under_payment)
        when "u_age" then @batches_o.where(age: ..@process_coverage.group_remit.agreement.get_rate_min_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
        when "o_age" then @batches_o.where(age: @process_coverage.group_remit.agreement.get_rate_max_age..).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
        when "unused" then @batches_o.where(unused: 1..)
        # when "health_decs" then @batches_o.joins(:batch_health_decs).where(loan_insurance_batches: { valid_health_dec: false }).distinct
        when "health_decs" then @batches_o.where(for_md: true)

        end
      else
        @batches = @batches_o
      end

      if params[:search_member].present?
        @batches = @batches_o.joins(coop_member: :member).where("members.last_name LIKE ? OR members.first_name LIKE ? OR members.middle_name LIKE ?", "%#{params[:search_member]}%",
        "%#{params[:search_member]}%", "%#{params[:search_member]}%")
      end

      if params[:f_sort].present?
        @batches = case params[:f_sort]
        when "amount_low" then @batches_o.order(loan_amount: :asc)
        when "amount_high" then @batches_o.order(loan_amount: :desc)
        when "age_low" then @batches_o.order(age: :asc)
        when "age_high" then @batches_o.order(age: :desc)
        when "premium_low" then @batches_o.order(premium: :asc)
        when "premium_high" then @batches_o.order(premium: :desc)
        when "effect_low" then @batches_o.order(effectivity_date: :asc)
        when "effect_high" then @batches_o.order(effectivity_date: :desc)
        when "expire_low" then @batches_o.order(expiry_date: :asc)
        when "expire_high" then @batches_o.order(expiry_date: :desc)
        end
      end

      @group_remit = @process_coverage.group_remit

      @pagy_batch, @filtered_batches  = pagy(@batches, limit: 50, page_param: :p_batch, link_extra: 'data-turbo-frame="pc_pagination1"')

      @transmittal = TransmittalOr.get_or_transmittal(@group_remit)

      @total_net_prem = @process_coverage.sum_batches_net_premium

    elsif Plan::GROUP_PLANS_ACRONYMS.include?(@plan.acronym)

      @insured_types = @process_coverage.group_remit.agreement.agreement_benefits.insured_types.symbolize_keys.values
      @insured_types2 = @process_coverage.group_remit.agreement.agreement_benefits
      puts "insured type id: #{@insured_types}"
      if params[:insured_type].present?
        @batches_o = @process_coverage.group_remit.batches.joins(coop_member: [:member]).where(agreement_benefit_id: params[:insured_type])
      else
        @batches_o = @process_coverage.group_remit.batches.includes(coop_member: :member)
      end

      if params[:search].present?
        @batches = case params[:search]
        when "regular_new" then @batches_o.where(age: 18..65, status: 0)
        when "regular_ren" then @batches_o.where(age: 18..65, status: 1..2)
        when "reinstatement" then @batches_o.where(status: 3)
        when "pending" then @batches_o.where(insurance_status: :pending)
        when "denied" then @batches_o.where(insurance_status: :denied)
        when "fr" then @batches_o.where(insurance_status: :for_review)
        when "app" then @batches_o.where(insurance_status: :approved)
        when "overage" then @batches_o.where(age: 66..)
        when "reconsider" then @batches_o.where(status: :for_reconsideration)
        when "substandard" then @batches_o.where(substandard: true)
        when "for_nml" then @batches_o.where(id: @process_coverage.group_remit.get_for_nmls)
        when "over" then @batches_o.where(payment_category: :over_payment)
        when "under" then @batches_o.where(payment_category: :under_payment)
        when "u_age" then @batches_o.where(age: ..@process_coverage.group_remit.agreement.get_rate_min_age).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
        when "o_age" then @batches_o.where(age: @process_coverage.group_remit.agreement.get_rate_max_age..).where.not(birthdate: Batch::DEFAULT_DATE_NO_BDAY)
        # when "health_decs" then @batches_o.joins(:batch_health_decs).where(loan_insurance_batches: { valid_health_dec: false }).distinct
        when "health_decs" then @batches_o.where(for_md: true)
        end
      else
        @batches = @batches_o
      end

      if params[:search_member].present?
        @batches = @batches_o.joins(coop_member: :member).where("members.last_name LIKE ? OR members.first_name LIKE ? OR members.middle_name LIKE ?", "%#{params[:search_member]}%",
        "%#{params[:search_member]}%", "%#{params[:search_member]}%")
      end

      @pagy_batch, @filtered_batches  = pagy(@batches, limit: 50, page_param: :batch, link_extra: 'data-turbo-frame="pc_pagination"')

      @process_cov = ProcessCoverage.includes(group_remit: { batches: [:batch_remarks, coop_member: :member ] }).find(params[:id])

      @batches_x = @process_coverage.group_remit.batches
      @total_life_cov = ProductBenefit.total_cov_amt(@batches_x)

      @group_remit = @process_coverage.group_remit

      # principal premium
      @principal_net_prem = @process_coverage.get_principal_prem

      # # dependent premium
      # @batch_dependents_net_prem = BatchDependent.gross_prem(@group_remit.id) - (BatchDependent.coop_sf_amt(@group_remit.id) + BatchDependent.agent_sf_amt(@group_remit.id))

      #DEPENDENT PREMIUM
      @approved_dep_prem = BatchDependent.total_premium_due(@batches_o, "approved")
      @approved_dep_coop_sf = BatchDependent.total_coop_sf(@batches_o, "approved")
      @approved_dep_count = BatchDependent.count_dependents(@batches_o, "approved")

      @denied_dep_prem = BatchDependent.total_premium_due(@batches_o, "denied")
      @denied_dep_coop_sf = BatchDependent.total_coop_sf(@batches_o, "denied")
      @denied_dep_count = BatchDependent.count_dependents(@batches_o, "denied")

      @pending_dep_prem = BatchDependent.total_premium_due(@batches_o, "pending")
      @pending_dep_coop_sf = BatchDependent.total_coop_sf(@batches_o, "pending")
      @pending_dep_count = BatchDependent.count_dependents(@batches_o, "pending")

      @all_dep_prem = BatchDependent.total_premium_due(@batches_o, "all")
      @all_dep_coop_sf = BatchDependent.total_coop_sf(@batches_o, "all")
      @all_dep_count = BatchDependent.count_dependents(@batches_o, "all")

      @batch_dependents = BatchDependent.where(batch: @batches_o.pluck(:id))

      @pagy_dep_batch, @filtered_dep_batches  = pagy(@batch_dependents, limit: 10, page_param: :d_batch, link_extra: 'data-turbo-frame="dep_pagination"')

      # @total_net_prem = @principal_net_prem + @batch_dependents_net_prem
    end

    @cashier_entries = @group_remit.cashier_entries.posted

    @process_remarks = @process_coverage.process_remarks

    @pagy_rem, @filtered_remarks = pagy(@process_remarks, limit: 3, page_param: :remark, link_extra: 'data-turbo-frame="pagination"')

    klass_name = @process_coverage.group_remit.batches.first.class.name
    @total_gross_prem = @process_coverage.sum_batches_gross_prem(klass_name)

    @prs = @process_coverage.group_remit.payments.where.not(status: :for_initialize)
  end

  # GET /process_coverages/new
  def new
    @process_coverage = ProcessCoverage.new
  end

  def set_premium_batch
    case params[:batch_type]
    when "LoanInsurance::Batch"
      @batch = LoanInsurance::Batch.find(params[:batch])
    else
      @batch = Batch.find(params[:batch])
    end
  end

  def adjust_lppi_cov
    @batch = LoanInsurance::Batch.find(params[:batch])
  end

  def transfer_to_md
    case params[:batch_type]
    when "LoanInsurance::Batch"
      @batch = LoanInsurance::Batch.find(params[:batch])
    else
      @batch = Batch.find(params[:batch])
    end

    respond_to do |format|
      @batch.batch_remarks.create(remark: "For M.D. Recommendation", status: :md_reco, user: current_user.userable)
      @batch.update(for_md: true, insurance_status: :md_recom)
      format.html { redirect_to @process_coverage, notice: "Batch sent to M.D. for review"  }
    end

  end


  def recompute_coop_sf
    @process_coverage = ProcessCoverage.find(params[:id])
    @process_coverage.group_remit.loan_batches.includes(:rate).each do |batch|
      coop_sf_percentage = batch.rate&.coop_sf.to_d || 0
      coop_sf_decimal = coop_sf_percentage / 100
      batch.coop_sf_amount = batch.system_premium * coop_sf_decimal
      batch.save!
    end

    redirect_to @process_coverage, notice: "Recomputed successfully"
  end

  def edit_collection_receipt
    @process_coverage = ProcessCoverage.find(params[:id])
    @group_remit = @process_coverage.group_remit
  end


  def add_collection_receipt
    @process_coverage = ProcessCoverage.find(params[:id])
    @group_remit = @process_coverage.group_remit
  
    if @group_remit.update(receipt_params)
      redirect_to @process_coverage, notice: "Collection receipt added."
    else
      puts @group_remit.errors.full_messages
      render :edit_collection_receipt, status: :unprocessable_entity
    end
  end

  def recompute
    @group_remit = @process_coverage.group_remit
    @ctr = @group_remit.batches.recompute(@group_remit.batches, current_user)

    if @ctr > 0
      redirect_to @process_coverage, notice: "#{@ctr} coverages has been recomputed."
    else
      redirect_to @process_coverage, alert: "No coverages has been recomputed."
    end
  end

  def update_batch_prem
    # raise 'errors'
    @group_remit = @process_coverage.group_remit
    batch_id = params.dig(:process_coverage, :batch) || params[:batch]
    rate = params.dig(:process_coverage, :premium) || params[:premium]

    type = case params.dig(:process_coverage, :adjust)
    when "1" then true
    else
      false
    end


    case @process_coverage.get_batch_class_name
    when "LoanInsurance::Batch"
      @batch = LoanInsurance::Batch.find_by(id: batch_id)
      @adjusted_cov = @batch.add_adjustment(rate.to_d, current_user, type)
    else
      @batch = Batch.find_by(id: batch_id)
      @premium = rate.to_d
      @batch.set_premium_and_sf_for_reconsider(@group_remit, @premium, type)
    end


    # @batch.insurance_status = :pending
    # @batch.batch_remarks.build(remark: "Adjusted Premium and Coverage set.", status: :prem_adjust, user_type: "Employee", user_id: current_user.userable.id)

    respond_to do |format|
      if @batch.save!
        if @process_coverage.get_plan_acronym == "LPPI"
          @group_remit.update(status: :with_substandard_members)
          format.html { redirect_to process_coverage_path(@process_coverage), notice: "Batch Premium Updated!"}
        else
          @group_remit.update(status: :with_pending_members)
          format.html { redirect_to process_coverage_path(@process_coverage, search: "reconsider"), notice: "Batch Premium Updated!"}
        end
      end
    end

  end

  def update_batch_cov
    @group_remit = @process_coverage.group_remit

    @batch = LoanInsurance::Batch.find_by(id: params[:process_coverage][:batch])
    loan_amount = params[:process_coverage][:loan_amount]
    @batch.adjusted_cov = loan_amount
    @batch.insurance_status = :pending
    @batch.batch_remarks.build(remark: "Adjusted Coverage set. Coverage: #{@batch.loan_amount}", status: :cov_adjust, user_type: "Employee", user_id: current_user.userable.id)

    respond_to do |format|
      if @batch.save!
        @group_remit.update(status: :with_substandard_members)
        format.html { redirect_to process_coverage_path(@process_coverage), notice: "Batch Coverage Updated!"}
      end
    end
  end

  def approve
    @status = params[:status] if params[:status].present?
    @max_amount = params[:max_amount].to_i
    @total_life_cov = params[:total_life_cov].to_i
    @total_gross_prem = params[:total_gross_prem].to_i

    @process_coverage = ProcessCoverage.find_by(id: params[:id])
    klass_name = @process_coverage.group_remit.batches.first.class.name
    # binding.pry
    result = @process_coverage.approval(current_user, @total_gross_prem, @status)

      respond_to do |format|
        if result == :within_ua_authority_level || result == :approved_by_head || result == :approved_by_vp || result == :approved_by_branch_head || result == :approved_by_life_ops_head || result == :approved_by_coso
          format.html { redirect_to @process_coverage, notice: "Process Coverage Approved" }
        elsif result == :for_head_approval || result == :with_deficiency
          format.html { redirect_to @process_coverage, notice: "Process Coverage for Head Approval" }
        elsif result == :for_vp_approval
          format.html { redirect_to @process_coverage, notice: "Process Coverage for V.P. Approval" }
        end
      end

    @process_coverage.group_remit.set_total_premiums_and_fees
  end

  def refund_form
    @request_type = params[:type]
    @amount = @process_coverage.group_remit.denied_premiums
  end

  def refund
    request_type = params[:process_coverage][:request_type]

    if request_type.present?
      amount = params[:process_coverage][:amount].to_f
      payment_type = params[:process_coverage][:payment_type].to_i
      particulars = params[:process_coverage][:particulars]

      request = VoucherRequestService.new(@process_coverage, amount, :refund, current_user, payment_type, nil, request_type, particulars)
    else
      request = VoucherRequestService.new(@process_coverage, @process_coverage.group_remit.refund_amount, :refund, current_user)
    end

    if request.create_request
      redirect_to process_coverage_path(@process_coverage), notice: "Refund request sent!"
    else
      redirect_to process_coverage_path(@process_coverage), alert: "Error sending refund request!"
    end
  end

  def deny
    @process_coverage = ProcessCoverage.find_by(id: params[:id])

    respond_to do |format|
      if @process_coverage.update_attribute(:status, "denied")
        format.html { redirect_to process_coverage_path(@process_coverage), alert: "Process Coverage Denied!" }
      end
    end
  end

  def reassess
    @process_coverage = ProcessCoverage.find_by(id: params[:id])
    @group_remit = @process_coverage.group_remit

    respond_to do |format|
      if @process_coverage.update_attribute(:status, "reassess")
        @group_remit.update_attribute(:status, "under_review")
        format.html { redirect_to process_coverage_path(@process_coverage), notice: "Process Coverage For Reassessment!" }
      end
    end
  end

  def reprocess
    result = @process_coverage.update_reprocess(current_user, params[:status])
    if result == :requested
      msg = "Request to reprocess submitted."
    elsif result == :approved
      msg = "Request to reprocess Approved"
    elsif result == :denied
      msg = "Request to reprocess Denied"
    end

    redirect_to @process_coverage, notice: msg
  end

  def approve_batch
    # raise 'errors'
    @page = params[:current_page]
    @batch = case params[:batch_type]
    when "LoanInsurance::Batch"
      LoanInsurance::Batch.find(params[:batch])
    else
      Batch.find(params[:batch])
    end

    respond_to do |format|
      if (@batch.class.name == "Batch") && (@batch.batch_dependents.for_review.count > 0 || @batch.batch_dependents.pending.count > 0)
        format.html { redirect_to process_coverage_path(@process_coverage), alert: "Please check pending and/or for review dependent(s) for that coverage." }
      else
        if @batch.update_attribute(:insurance_status, 0)
          format.html { redirect_to process_coverage_path(@process_coverage, p_batch: @page), notice: "Batch Approved!" }
          format.turbo_stream
        end
      end
    end
  end

  def approve_dependent
    @dependent = BatchDependent.find(params[:dependent])
    @batch = @dependent.batch
    @group_remit = @batch.group_remits.find(params[:group_remit_id])

    respond_to do |format|
      if @dependent.update_attribute(:insurance_status, 0)
        format.html { redirect_to show_all_group_remit_batch_dependents_path(@group_remit, @batch, process_coverage_id: params[:id]), notice: "Dependent Approved!" }
        format.turbo_stream { render turbo_stream: turbo_stream.update("approved_message", partial: "layouts/notification") }
      end
    end
  end

  def pending_batch
    # raise 'errors'
    @batch = case params[:batch_type]
    when "LoanInsurance::Batch"
      LoanInsurance::Batch.find(params[:batch])
    else
      Batch.find(params[:batch])
    end

  end

  def deny_batch
    @batch = case params[:batch_type]
    when "LoanInsurance::Batch"
      LoanInsurance::Batch.find(params[:batch])
    else
      Batch.find(params[:batch])
    end

    if (@batch.class.name == "Batch") && (@batch.batch_dependents.for_review.count > 0 || @batch.batch_dependents.pending.count > 0)
      redirect_to process_coverage_path(@process_coverage), alert: "Please check pending and/or for review dependent(s) for that coverage."
    else
      respond_to do |format|
        if @batch.update_attribute(:insurance_status, 1)
          format.html { redirect_to process_coverage_path(@process_coverage), alert: "Batch Denied!" }
        end
      end
    end
  end


  def modal_remarks

    @batch = case params[:batch_type]
    when "LoanInsurance::Batch"
      LoanInsurance::Batch.find(params[:batch])
    when "BatchDependent"
      BatchDependent.find(params[:batch])
    else
      Batch.find(params[:batch])
    end

    @batch_remarks = @batch.batch_remarks# .where(remarkable_type: @batch.class.name)
    @pagy_br, @filtered_br = pagy(@batch_remarks, items: 3, page_param: :b_remarks, link_extra: 'data-turbo-frame="reg_form_modal"')
    @process_coverage = ProcessCoverage.find(params[:id])
  end

  # GET /process_coverages/1/edit
  def edit
  end

  # POST /process_coverages
  def create
    @process_coverage = ProcessCoverage.new(process_coverage_params)

    if @process_coverage.save
      redirect_to @process_coverage, notice: "Process coverage was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # def psheet
  #   @batches_x = @process_coverage.group_remit.batches
  #   @total_life_cov = case @process_coverage.get_plan_acronym
  #   when "LPPI"
  #     @process_coverage.group_remit.total_loan_amount("psheet")
  #   else
  #     ProductBenefit.joins(agreement_benefit: :batches).where("batches.id IN (?)", @batches_x.pluck(:id)).where(batches: { insurance_status: :approved }).where("product_benefits.benefit_id = ?", 1).sum(:coverage_amount)
  #   end
  #   respond_to do |format|
  #     format.html
  #     format.pdf do
  #       pdf = PsheetPdf.new(@process_coverage, view_context)
  #       send_data pdf.render,
  #       filename: "PSHEET_#{@process_coverage.id}.pdf",
  #       type: "application/pdf",
  #       disposition: "inline"
  #     end
  #   end
  # end

  def psheet
    @batches_x = @process_coverage.group_remit.batches
    @total_life_cov = case @process_coverage.get_plan_acronym
    when "LPPI"
      @process_coverage.group_remit.total_loan_amount("psheet")
    else
      ProductBenefit.joins(agreement_benefit: :batches).where("batches.id IN (?)", @batches_x.pluck(:id)).where(batches: { insurance_status: :approved }).where("product_benefits.benefit_id = ?", 1).sum(:coverage_amount)
    end
    respond_to do |format|
      format.html
      format.pdf do
        render pdf: "PSHEET ##{@process_coverage.id}",
        template: "process_coverages/psheet",
        formats: [:html],
        page_size: "A4",
        layouts: "pdf",
        viewport_size: '1280x1024'
        # pdf = DeniedPdf.new(@process_coverage, view_context)
        # send_data pdf.render,
        # filename: "PC-#{@process_coverage.id}.pdf",
        # type: "application/pdf",
        # disposition: "inline"
      end
    end

  end

  def letters
    @title = params[:letter_type].gsub('_', ' ').upcase

    @batches = case params[:letter_type]
    when "under_payment" then AdjustedCoverage.where(coverageable: @process_coverage.group_remit.batches)
    # when "under_payment" then @process_coverage.group_remit.batches.where(payment_category: :under_payment)
    when "no_bday" then @process_coverage.group_remit.get_filtered_batches("no_bday")
    when "reconsider" then @process_coverage.group_remit.get_filtered_batches("reconsider")
    when "denied" then @process_coverage.group_remit.get_filtered_batches("denied")
    when "fme" then @process_coverage.group_remit.get_filtered_batches("fme")
    end

    respond_to do |format|
      format.pdf do
        pdf = case params[:letter_type]
        when "under_payment" then UnderpaymentPdf.new(@process_coverage, @batches, view_context)
        when "no_bday" then NoBdayPdf.new(@process_coverage, @batches, view_context)
        when "reconsider" then ReconsiderPdf.new(@process_coverage, @batches, view_context)
        when "denied" then DeniedPdf.new(@process_coverage, @batches, view_context)
        when "fme" then DeniedPdf.new(@process_coverage, @batches, view_context)
        end

        send_data pdf.render,
        filename: "PC-#{@process_coverage.id}-#{@title}-LETTER.pdf",
        type: "application/pdf",
        disposition: "inline"
      end
    end
  end

  # PATCH/PUT /process_coverages/1
  def update
    if @process_coverage.update(process_coverage_params)
      redirect_to @process_coverage, notice: "Process coverage was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /process_coverages/1
  def destroy
    @process_coverage.destroy
    redirect_to process_coverages_url, notice: "Process coverage was successfully destroyed."
  end

  private
  # Use callbacks to share common setup or constraints between actions.
  def set_process_coverage
    @process_coverage = ProcessCoverage.find(params[:id])
  end

  # Only allow a list of trusted parameters through.
  def process_coverage_params
    params.require(:process_coverage).permit(:group_remit_id, :agent_id, :effectivity, :expiry, :status)
  end

  def receipt_params
    params.require(:group_remit).permit(:official_receipt, :or_date)
  end
end
