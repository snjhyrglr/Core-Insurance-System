class LppiRateMatricesController < ApplicationController
  before_action :set_lppi_rate_matrix, only: %i[ show edit update destroy ]

  # GET /lppi_rate_matrices
  def index
    @lppi_rate_matrices = LppiRateMatrix.all
  end

  # GET /lppi_rate_matrices/1
  def show
  end

  # GET /lppi_rate_matrices/new
  def new
    @lppi_rate_matrix = LppiRateMatrix.new
  end

  # GET /lppi_rate_matrices/1/edit
  def edit
  end

  # POST /lppi_rate_matrices
  def create
    @lppi_rate_matrix = LppiRateMatrix.new(lppi_rate_matrix_params)

    if @lppi_rate_matrix.save
      redirect_to @lppi_rate_matrix, notice: "Lppi rate matrix was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /lppi_rate_matrices/1
  def update
    if @lppi_rate_matrix.update(lppi_rate_matrix_params)
      redirect_to @lppi_rate_matrix, notice: "Lppi rate matrix was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /lppi_rate_matrices/1
  def destroy
    @lppi_rate_matrix.destroy
    redirect_to lppi_rate_matrices_url, notice: "Lppi rate matrix was successfully destroyed.", status: :see_other
  end

  def selected_comm
    @rate = params[:rate].to_f
    @target = params[:target]

    @selected_rate = LppiRateMatrix.find_by(min_annual_rate: ..@rate, max_annual_rate: @rate..)
    binding.pry
    respond_to do |format|
      format.turbo_stream
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_lppi_rate_matrix
      @lppi_rate_matrix = LppiRateMatrix.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def lppi_rate_matrix_params
      params.require(:lppi_rate_matrix).permit(:min_age, :max_age, :min_coverage, :max_coverage, :min_annual_rate, :max_annual_rate, :max_allowed_comm, :annual_rate_tpd, :annual_rate_add, :annual_rate_adb)
    end
end
