class GyrtRatesController < ApplicationController
  before_action :set_gyrt_rate, only: %i[ show edit update destroy ]

  # GET /gyrt_rates
  def index
    @gyrt_rates = GyrtRate.all
  end

  # GET /gyrt_rates/1
  def show
  end

  # GET /gyrt_rates/new
  def new
    @gyrt_rate = GyrtRate.new
  end

  # GET /gyrt_rates/1/edit
  def edit
  end

  # POST /gyrt_rates
  def create
    @gyrt_rate = GyrtRate.new(gyrt_rate_params)

    if @gyrt_rate.save
      redirect_to @gyrt_rate, notice: "Gyrt rate was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /gyrt_rates/1
  def update
    if @gyrt_rate.update(gyrt_rate_params)
      redirect_to @gyrt_rate, notice: "Gyrt rate was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /gyrt_rates/1
  def destroy
    @gyrt_rate.destroy
    redirect_to gyrt_rates_url, notice: "Gyrt rate was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_gyrt_rate
      @gyrt_rate = GyrtRate.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def gyrt_rate_params
      params.require(:gyrt_rate).permit(:age, :life_rate, :add_rate, :tpd_rate)
    end
end
