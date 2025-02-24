class Pfrs::InsuranceContractsController < ApplicationController
  before_action :set_pfrs_insurance_contract, only: %i[ show destroy ]
  def index_cohorts
    @cohorts = Pfrs::Cohort.all
  end

  def select_cohort
    @cohort = Pfrs::Cohort.find(params[:id])
  end

  def index
    @insurance_contracts = Pfrs::InsuranceContract.all
  end

  def show 
  end

  def destroy
    @insurance_contract.destroy
    redirect_to pfrs_insurance_contracts_url, notice: "Contract was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_pfrs_insurance_contract
      @insurance_contract = Pfrs::InsuranceContract.find(params[:id])
    end
end
