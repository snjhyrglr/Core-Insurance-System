class TargetsController < ApplicationController
  before_action :set_target, only: %i[ show edit update destroy ]

  # GET /targets
  def index
    @targets = Target.all
  end

  # GET /targets/1
  def show
  end

  # GET /targets/new
  def new
    @target = Target.new
  end

  # GET /targets/1/edit
  def edit
  end

  # POST /targets
  def create
    @target = Target.new(target_params)
    @target.territory = @target.geo_region.branch.territory
    if @target.save
      redirect_to targets_url, notice: "Target was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /targets/1
  def update
    @target.territory = @target.geo_region.branch.territory
    if @target.update(target_params)
      redirect_to targets_url, notice: "Target was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /targets/1
  def destroy
    @target.destroy
    redirect_to targets_url, notice: "Target was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_target
      @target = Target.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def target_params
      params.require(:target).permit(:agent_id, :plan_id, :geo_region_id, :territory_id, :fiscal_year_id, :amount)
    end
end
