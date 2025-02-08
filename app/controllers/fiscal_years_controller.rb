class FiscalYearsController < ApplicationController
  before_action :set_fiscal_year, only: %i[ show edit update destroy ]

  # GET /fiscal_years
  def index
    @fiscal_years = FiscalYear.all
  end

  # GET /fiscal_years/1
  def show
  end

  # GET /fiscal_years/new
  def new
    @fiscal_year = FiscalYear.new
  end

  # GET /fiscal_years/1/edit
  def edit
  end

  # POST /fiscal_years
  def create
    @fiscal_year = FiscalYear.new(fiscal_year_params)

    if @fiscal_year.save
      redirect_to fiscal_years_url, notice: "Fiscal year was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /fiscal_years/1
  def update
    if @fiscal_year.update(fiscal_year_params)
      redirect_to fiscal_years_url, notice: "Fiscal year was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /fiscal_years/1
  def destroy
    @fiscal_year.destroy
    redirect_to fiscal_years_url, notice: "Fiscal year was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_fiscal_year
      @fiscal_year = FiscalYear.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def fiscal_year_params
      params.require(:fiscal_year).permit(:name, :start_date, :end_date)
    end
end
