class LoanInsurance::RatesController < ApplicationController
  before_action :set_rate, only: %i[ show edit update destroy change_status ]

  # GET /loan_insurance/rates
  def index
    @rates = LoanInsurance::Rate.all
    @grouped_rates = @rates.group_by(&:agreement)
  end

  def change_status
    @agreement = @rate.agreement
    @rate.update(active: params[:status], editor_id: current_user.id)

    redirect_to @agreement, notice: "Rate status was successfully updated."
  end

  # GET /loan_insurance/rates/1
  def show
  end

  # GET /loan_insurance/rates/new
  def new
    # @rate = LoanInsurance::Rate.new
    @agreement = Agreement.find_by(id: params[:a_id])
    @rate = @agreement.loan_rates.build
  end

  # GET /loan_insurance/rates/1/edit
  def edit
  end

  # POST /loan_insurance/rates
  def create
    @agreement = Agreement.find(params[:agreement])
    @rate = @agreement.loan_rates.build(rate_params)
    @rate.creator_id = current_user.id

    if @rate.save
      redirect_to @agreement, notice: "#{@agreement.plan.acronym} Rate was successfully added."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /loan_insurance/rates/1
  def update
    @rate.monthly_rate = rate_params[:annual_rate].to_d / 12
    @rate.daily_rate = rate_params[:annual_rate].to_d / 365
    @rate.editor_id = current_user.id

    if @rate.update(rate_params)
      # redirect_to @rate, notice: "Rate was successfully updated."
      redirect_back fallback_location: @agreement, notice: "LPPI Rate was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /loan_insurance/rates/1
  def destroy
    @rate.destroy
    redirect_to @agreement, alert: "Rate removed", status: :see_other
  end

  private
  # Use callbacks to share common setup or constraints between actions.
  def set_rate
    @rate = LoanInsurance::Rate.find(params[:id])
    @agreement = Agreement.find(@rate.agreement.id)
  end

  # Only allow a list of trusted parameters through.
  def rate_params
    params.require(:loan_insurance_rate).permit(:agreement_id, :min_age, :max_age, :annual_rate, :min_amount, :max_amount, :coop_sf, :agent_sf, :nel, :nml, :contestability, :markup_rate, :markup_sf, :grace_period_rate)
  end
end
