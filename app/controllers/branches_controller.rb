class BranchesController < ApplicationController
  before_action :set_branch, only: %i[ show edit update destroy ]

  # GET /branches
  def index

    @branches = Branch.all
  end

  # GET /branches/1
  def show
  end

  # GET /branches/new
  def new
    @branch = Branch.new
  end

  # GET /branches/1/edit
  def edit
  end

  # POST /branches
  def create
    @branch = Branch.new(branch_params)

    respond_to do |format|
      if @branch.save!
        format.html { redirect_to request.referer, notice: "Branch was successfully created." }
        format.json { render :show, status: :created, location: @branch }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @branch.errors, status: :unprocessable_entity }
        format.turbo_stream { render :form_update, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /branches/1
  def update
    respond_to do |format|
      if @branch.update(branch_params)
        format.html { redirect_to request.referer, notice: "Branch was successfully updated." }
        format.json { render :show, status: :created, location: @branch }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @branch.errors, status: :unprocessable_entity }
        format.turbo_stream { render :form_update, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /branches/1
  def destroy
    @branch.destroy
    redirect_to branches_url, notice: "Branch was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_branch
      @branch = Branch.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def branch_params
      params.require(:branch).permit(:code, :name, :branch_code, :approver, :position, :initials, :territory_id, :geo_region_id, :geo_province_id, :geo_municipality_id, :geo_barangay_id, :street, :tel_no, :tin)
    end
end
