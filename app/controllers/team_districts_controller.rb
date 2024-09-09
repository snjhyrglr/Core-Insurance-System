class TeamDistrictsController < ApplicationController
  before_action :set_team_district, only: %i[ show edit update destroy ]
  
  def new
    @team = Team.find(params[:p])
    @team_district = TeamDistrict.new()
    @team_district.team = @team
  end

  def create
    @team_district = TeamDistrict.new(team_district_params)
    @team = @team_district.team
    if @team_district.save
      return redirect_to team_url(@team), notice: "District was successfully created."
    else
      render :new, status: :unprocessable_entity
      format.turbo_stream { render :form_update, status: :unprocessable_entity }
      format.turbo_stream { render :form_update, status: :unprocessable_entity }
    end
  end

  def destroy
    @team_district.destroy
    return redirect_to team_url(@team), notice: "District was successfully created."
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_special_arrangement
      @team_district = TeamDistrict.find(params[:id])
      @team = @team_district.team
    end

    # Only allow a list of trusted parameters through.
    def team_district_params
      params.require(:team_district).permit(:team_id, :cooperative_id, :coop_branch_id)
    end
end
