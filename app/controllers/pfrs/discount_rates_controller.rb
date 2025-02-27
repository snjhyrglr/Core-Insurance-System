class Pfrs::DiscountRatesController < ApplicationController
  before_action :set_pfrs_discount_rate, only: %i[ show edit update destroy ]

  # GET /pfrs/discount_rates
  def index
    @pfrs_discount_rates = Pfrs::DiscountRate.all
  end

  # GET /pfrs/discount_rates/1
  def show
  end

  # GET /pfrs/discount_rates/new
  def new
    @pfrs_discount_rate = Pfrs::DiscountRate.new
  end

  # GET /pfrs/discount_rates/1/edit
  def edit
  end

  # POST /pfrs/discount_rates
  def create
    @pfrs_discount_rate = Pfrs::DiscountRate.new(pfrs_discount_rate_params)

    if @pfrs_discount_rate.save
      redirect_to pfrs_discount_rates_url, notice: "Discount rate was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /pfrs/discount_rates/1
  def update
    if @pfrs_discount_rate.update(pfrs_discount_rate_params)
      redirect_to pfrs_discount_rates_url, notice: "Discount rate was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /pfrs/discount_rates/1
  def destroy
    @pfrs_discount_rate.destroy
    redirect_to pfrs_discount_rates_url, notice: "Discount rate was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_pfrs_discount_rate
      @pfrs_discount_rate = Pfrs::DiscountRate.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def pfrs_discount_rate_params
      params.require(:pfrs_discount_rate).permit(:year, :rate)
    end
end
