class Pfrs::IfrsGroupsController < ApplicationController
  before_action :set_pfrs_ifrs_group, only: %i[ show edit update destroy ]

  # GET /pfrs/ifrs_groups
  def index
    @pfrs_ifrs_groups = Pfrs::IfrsGroup.all
  end

  # GET /pfrs/ifrs_groups/1
  def show
  end

  # GET /pfrs/ifrs_groups/new
  def new
    @pfrs_ifrs_group = Pfrs::IfrsGroup.new
  end

  # GET /pfrs/ifrs_groups/1/edit
  def edit
  end

  # POST /pfrs/ifrs_groups
  def create
    @pfrs_ifrs_group = Pfrs::IfrsGroup.new(pfrs_ifrs_group_params)

    if @pfrs_ifrs_group.save
      redirect_to @pfrs_ifrs_group, notice: "Ifrs group was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /pfrs/ifrs_groups/1
  def update
    if @pfrs_ifrs_group.update(pfrs_ifrs_group_params)
      redirect_to @pfrs_ifrs_group, notice: "Ifrs group was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /pfrs/ifrs_groups/1
  def destroy
    @pfrs_ifrs_group.destroy
    redirect_to pfrs_ifrs_groups_url, notice: "Ifrs group was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_pfrs_ifrs_group
      @pfrs_ifrs_group = Pfrs::IfrsGroup.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def pfrs_ifrs_group_params
      params.require(:pfrs_ifrs_group).permit(:group_type, :end_date)
    end
end
