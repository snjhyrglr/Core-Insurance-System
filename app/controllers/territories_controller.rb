class TerritoriesController < ApplicationController
  before_action :set_territory, only: %i[ show edit update destroy ]

  # GET /territories
  def index
    @territories = Territory.all
  end

  # GET /territories/1
  def show
  end

  # GET /territories/new
  def new
    @territory = Territory.new
  end

  # GET /territories/1/edit
  def edit
  end

  # POST /territories
  def create
    @territory = Territory.new(territory_params)

    if @territory.save
      redirect_to territories_path, notice: "Territory was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /territories/1
  def update
    if @territory.update(territory_params)
      redirect_to territories_path, notice: "Territory was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /territories/1
  def destroy
    @territory.destroy
    redirect_to territories_url, notice: "Territory was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_territory
      @territory = Territory.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def territory_params
      params.require(:territory).permit(:name, :coso_id)
    end
end
