class AgreementsController < ApplicationController
  load_and_authorize_resource only: %i[ index show new create edit update destroy ]
  before_action :set_paper_trail_whodunnit # paper_trail
  # before_action :check_employee
  before_action :set_agreement, only: %i[ show edit update destroy show_details update_ors import_rates upload_masterlist add_units create_ab masterlist denied_members destroy_denied_members]

  # GET /agreements
  def index
    @plans = Plan.all
    if current_user.userable_type == "CoopUser"
      @agreements_x = current_user.userable.cooperative.agreements.where(deleted: 0)
    elsif current_user.userable_type == "Agent"
      @agreements_x = current_user.userable.agreements.where(deleted: 0)
    elsif current_user.is_coso? 
      @agreements_x = Agreement.joins(geo_region: :branch)
      .where(deleted: 0, branches: { territory: @my_branch.territory })
    elsif current_user.is_branch_head?
      @agreements_x = Agreement.joins(geo_region: :branch)
      .where(deleted: 0, branches: { id: @my_branch.id })
    else
      @agreements_x = Agreement.where(deleted: 0).all
    end


    if params[:search].present?
      @agreements = @agreements_x.filtered(params[:search])
    else
      @agreements = @agreements_x
    end

    if params[:f].present?
      @agreements = @agreements_x.joins(:plan).where(plan: { id: params[:f] })
    end

    if params[:transfer].present?
      @agreements = @agreements_x.where(transferred: true)
    end

    if ActiveModel::Type::Boolean.new.cast(params[:no_rates])
      @agreements = @agreements.no_rates
    end

    @agreements = @agreements.per_territory(current_user) if current_user.is_coso?
    @pagy_agreements, @filtered_agreements = pagy(@agreements, items: 15, page_param: :a)

    respond_to do |format|
      format.html
      format.xlsx {
        # method mappings for security purposes
        method_mappings = {
          "1" => :nl_moas,
          "2" => :qc_moas,
          "3" => :ilo_moas,
          "4" => :dvo_moas,
          "5" => :cdo_moas
        }.freeze

        if method_name = method_mappings[params[:t]]
          @agreement_per_territory = Agreement.with_rates.send(method_name)
          response.headers['Content-Disposition'] = 'attachment; filename="MOAs.xlsx"'
        else
          redirect_to authenticated_root_path, alert: "Invalid territory type"
        end
      }
    end
  end

  # GET /agreements/1
  def show
    @agreement_benefits = @agreement.agreement_benefits.where(principal_id: nil)
    @masterlist = @agreement.agreements_coop_members.where(status: "transferred")
  end

  def show_details
    authorize! :read, @agreement
  end

  def modal_list
    # current_user_agreements = current_user.userable.teams.agreements.distinct(:plan)
    current_user_agreements = Agreement.get_team_agreements(current_user.userable)

    @agreements = case params[:agreements]
      when "all" then current_user_agreements
      when "lppi" then current_user_agreements.includes(:plan).where(plan: { acronym: "LPPI" })
      when "gyrt" then current_user_agreements.includes(:plan).references(:plans).where("plans.acronym LIKE ?", "%GYRT%")
    end

    @pagy_agreements, @filtered_agreements = pagy(@agreements, items: 10, page_param: :agreement, link_extra: 'data-turbo-frame="agree_pagination"')
  end

  def update_ors
    @ors = Treasury::CashierEntry.get_ors(@agreement)
    if @ors.update!(agreement: @agreement)
      redirect_to @agreement, notice: "O.Rs agreement updated!"
    else
      redirect_to @agreement, alert: "No O.Rs to be updated!"
    end
  end

  def add_units
  end

  def create_ab
    @plan_unit = PlanUnit.find(params[:agreement][:unit])
    @agreement.add_units(@plan_unit)
    @agreement.creator = current_user
    respond_to do |format|
      if @agreement.save
        format.html { redirect_to @agreement, notice: "Unit successfully added" }
      else
        format.html { redirect_to @agreement, alert: @agreement.errors.full_messages.join('<br>').html_safe }
      end
    end
  end

  # GET /agreements/new
  def new
    # @agreement = Agreement.new(contestability: 12, nel: 25000, nml: 5000000, entry_age_from: 18, entry_age_to: 65, exit_age: 65)
    if current_user.userable_type == "Agent"
      @agreement = current_user.userable.agreements.build
    else
      if params[:cooperative].present?
        @cooperative = Cooperative.find(params[:cooperative])
        @plan = Plan.find(params[:plan]) if params[:plan].present?
        @agreement = Agreement.new(cooperative: @cooperative, plan: @plan)
      else
        @agreement = Agreement.new()
      end
    end
    unless params[:ar].nil?
      ar = AgreementRequest.find(params[:ar])
      @agreement.cooperative = ar.cooperative
      @agreement.plan = ar.plan
      ar.update!(status: :done)
    end
    # @agreement.agreement_benefits.build
    # @agreement.loan_rates.build
    special_arrangements = @agreement.special_arrangements.build
  end

  # GET /agreements/1/edit
  def edit
    @teams = Team.with_underwriting
  end

  # POST /agreements
  def create
    if current_user.userable_type == "Agent"
      @agreement = current_user.userable.agreements.build
    else
      @team = Team.find(params[:agreement][:team_id])
      @agreement = Agreement.new(agreement_params)
      @agreement.emp_agreements.build(
        employee: current_user.userable,
        team: @team
      )
    end

    @agreement.creator = current_user

    if @agreement.save
      redirect_to @agreement, notice: "Agreement was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /agreements/1
  def update
    # @team = Team.find(params[:agreement][:team_id])
    # @agreement.emp_agreements.build(employee: current_user.userable, team: @team)
    @agreement.creator = current_user if @agreement.creator.nil?
    @agreement.editor = current_user

    if @agreement.update(agreement_params)
      redirect_to @agreement, notice: "Agreement was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /agreements/1
  def destroy
    @agreement.update!(deleted: 1, editor_id: current_user.id)
    # raise "errors"
    redirect_to agreements_url, notice: "Agreement was successfully destroyed."
  end

  def selected
    @target = params[:target]
    @agreement_benefits = AgreementBenefit.where(agreement: params[:id])
    respond_to do |format|
      format.turbo_stream
    end
  end

  def import_agreements
    import_service = CsvImportService.new(:agreement, params[:file], nil, nil, current_user)
    import_result = import_service.import

    redirect_to agreements_url, notice: import_result
  end

  def import_rates
    import_service = CsvImportService.new(:rates, params[:file], nil, nil, current_user, agreement: @agreement)
    import_result = import_service.import

    redirect_to @agreement, notice: import_result
  end

  def upload_masterlist
    import_service = CsvImportService.new(:masterlist, params[:file], nil, nil, current_user, agreement: @agreement)
    import_message = import_service.import

    redirect_to @agreement, notice: "#{import_message[:success]} saved, #{import_message[:failed]} failed."
  end

  def masterlist
    @q = @agreement
         .agreements_coop_members
         .includes(coop_member: :member)
         .where(status: "transferred")
         .ransack(params[:q])

    @masterlist = @q.result.order("coop_members.full_name") # Apply ordering after .result

    @pagy, @masterlist = pagy(@masterlist, items: 50)
  end

  def denied_members
    @denied_members = @agreement.denied_members
  end

  def destroy_denied_members
    @denied_members = @agreement.denied_members

    if @denied_members.destroy_all
      redirect_to @agreement, alert: "Rejected list deleted."
    end
  end

  private
  def set_agreement
    @agreement = Agreement.find(params[:id])
  end

  def agreement_params
    params.require(:agreement).permit(:remit_type, :moa_name, :team_id, :plan_id, :cooperative_id, :agent_id, :moa_no, :contestability, :nel, :nml, :anniversary_type, :transferred, :transferred_date, :previous_provider, :comm_type, :claims_fund, :claims_fund_amount, :entry_age_from, :entry_age_to, :exit_age, :coop_sf, :agent_sf, :minimum_participation, :reconsiderable, :unusable, :with_markup, :benefit_provision, :grace_period, :annualize,
      agreement_benefits_attributes: [:id, :name, :plan_id, :description, :min_age, :max_age, :exit_age, :insured_type, :with_dependent, :_destroy],
      anniversaries_attributes: [:id, :name, :anniversary_date, :_destroy],
      loan_rates_attributes: [:id, :min_age, :max_age, :monthly_rate, :annual_rate, :min_amount, :max_amount, :coop_sf, :agent_sf, :_destroy],
      special_arrangements_attributes: [:id, :arrangement, :_destroy],
      emp_agreements_attributes: [:id, :team_id])
  end
end
