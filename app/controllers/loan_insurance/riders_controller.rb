class LoanInsurance::RidersController < ApplicationController
  before_action :set_rate
  before_action :set_rider, only: %i[ show edit update destroy ]
  before_action :set_riders_and_benefits, only: %i[ new create edit update ]

  # GET /loan_insurance/riders
  def index
    @riders = @rate.riders
  end

  # GET /loan_insurance/riders/1
  def show
  end

  # GET /loan_insurance/riders/new
  def new
    @rider = @rate.riders.new
  end

  # GET /loan_insurance/riders/1/edit
  def edit
  end

  # POST /loan_insurance/riders
  def create
    @rider = @rate.riders.new(rider_params)
    @rider.monthly_prem_rate = set_monthly_rate(@rider.annual_prem_rate) if @rider.annual_prem_rate.present?

    if @rider.save
      respond_to do |format|
        format.html { redirect_to loan_insurance_rate_riders_path(@rate), notice: "Rider was successfully created." }
        format.turbo_stream
      end
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /loan_insurance/riders/1
  def update
    @rider.monthly_prem_rate = set_monthly_rate(@rider.annual_prem_rate) if @rider.annual_prem_rate.present?
    if @rider.update(rider_params)
      redirect_to loan_insurance_rate_riders_path(@rate), notice: "Rider was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /loan_insurance/riders/1
  def destroy
    @rider.destroy

    respond_to do |format|
      format.html { redirect_to loan_insurance_rate_riders_path(@rate), notice: "Rider was successfully destroyed.", status: :see_other }
      format.turbo_stream
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_rider
      @rider = @rate.riders.find(params[:id])
    end

    def set_rate
      @rate = LoanInsurance::Rate.find(params[:rate_id])
    end

    def set_riders_and_benefits
      @riders = @rate.riders.where.not(id: nil)
      if action_name == 'new'
        @benefits = Benefit.where.not(id: @riders.map(&:benefit_id)).order(:name)
      else
        @benefits = Benefit.all.order(:name)
      end
    end

    # Only allow a list of trusted parameters through.
    def rider_params
      params.require(:loan_insurance_rider).permit(:rate_id, :benefit_id, :coverage_amount, :premium, :principal_amount, :annual_prem_rate, :monthly_prem_rate, :coop_sf, :agent_sf)
    end

    def set_monthly_rate(annual_prem_rate)
      annual_prem_rate / 12
    end
end
