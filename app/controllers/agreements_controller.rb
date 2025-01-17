class AgreementsController < ApplicationController
  load_and_authorize_resource only: %i[ index show new create edit update destroy ]
  before_action :set_paper_trail_whodunnit # paper_trail
  before_action :check_employee
  before_action :set_agreement, only: %i[ show edit update destroy show_details update_ors import_rates upload_masterlist add_units create_ab ]

  # GET /agreements
  def index
    @plans = Plan.all
    @agreements_x = Agreement.all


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
    # @agreements = Agreement.all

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
          @agreement_per_territory = Agreement.send(method_name)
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

    if @agreement.save
      respond_to do |format|
        format.html { redirect_to @agreement, notice: "Unit successfully added" }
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
      # @team = Team.find(params[:agreement][:team_id])
      @agreement = Agreement.new(agreement_params)
      # @agreement.emp_agreements.build(
      #   employee: current_user.userable,
      #   team: @team
      # )
    end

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
    if @agreement.update(agreement_params)
      redirect_to @agreement, notice: "Agreement was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /agreements/1
  def destroy
    @agreement.destroy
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
    return redirect_to @agreement, alert: "No file uploaded!" if params[:file].nil?

    @agreement.masterlists = params[:file]

    if @agreement.save
      redirect_to @agreement, notice: "Masterlist uploaded!"
    else
      redirect_to @agreement, alert: "Unable to upload masterlist!"
    end
  end

  private
  # Use callbacks to share common setup or constraints between actions.
  def set_agreement
    @agreement = Agreement.find(params[:id])
  end

  # Only allow a list of trusted parameters through.
  def agreement_params
    # params.require(:agreement).permit(:plan_id, :cooperative_id, :proposal_id, :agent_id, :moa_no, :contestability, :nel, :nml, :anniversary_type, :transferred, :transferred_date, :previous_provider, :comm_type, :claims_fund, :entry_age_from, :entry_age_to, :exit_age)
    params.require(:agreement).permit(:moa_name, :team_id, :plan_id, :cooperative_id, :agent_id, :moa_no, :contestability, :nel, :nml, :anniversary_type, :transferred, :transferred_date, :previous_provider, :comm_type, :claims_fund, :claims_fund_amount, :entry_age_from, :entry_age_to, :exit_age, :coop_sf, :agent_sf, :minimum_participation, :reconsiderable, :unusable, :with_markup, :benefit_provision, :grace_period,
      agreement_benefits_attributes: [:id, :name, :plan_id, :description, :min_age, :max_age, :exit_age, :insured_type, :with_dependent, :_destroy],
      anniversaries_attributes: [:id, :name, :anniversary_date, :_destroy],
      loan_rates_attributes: [:id, :min_age, :max_age, :monthly_rate, :annual_rate, :min_amount, :max_amount, :coop_sf, :agent_sf, :_destroy],
      special_arrangements_attributes: [:id, :arrangement, :_destroy],
      emp_agreements_attributes: [:id, :team_id])
  end

  # def set_dummy_value
  #   @agreement.contestability = 12
  #   @agreement.nel  = 25000
  #   @agreement.nml = 5000000
  # end
end
