class GyrtProposalsController < ApplicationController
  before_action :set_gyrt_proposal, only: %i[ show edit update destroy ]

  # GET /gyrt_proposals
  def index
    @gyrt_proposals = GyrtProposal.all
  end

  # GET /gyrt_proposals/1
  def show
  end

  # GET /gyrt_proposals/new
  def new
    @gyrt_proposal = GyrtProposal.new
  end

  # GET /gyrt_proposals/1/edit
  def edit
  end

  # POST /gyrt_proposals
  def create
    @gyrt_proposal = GyrtProposal.new(gyrt_proposal_params)
    
    if @gyrt_proposal.save
      @gyrt_proposal.create_mortality_table(params[:gyrt_proposal][:file])
      @gyrt_proposal.update_total_prem
      redirect_to @gyrt_proposal, notice: "Gyrt proposal was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /gyrt_proposals/1
  def update
    if @gyrt_proposal.update(gyrt_proposal_params)
      redirect_to @gyrt_proposal, notice: "Gyrt proposal was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /gyrt_proposals/1
  def destroy
    @gyrt_proposal.destroy
    redirect_to gyrt_proposals_url, notice: "Gyrt proposal was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_gyrt_proposal
      @gyrt_proposal = GyrtProposal.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def gyrt_proposal_params
      params.require(:gyrt_proposal).permit(:cooperative_id, :plan_id, :ave_age, :member_count, :age_range, :coop_comm, :agent_comm, 
        proposal_benefits_attributes: [:id, :proposal_type, :proposal_id, :benefit_id, :cov_amount, :prem, :_destroy]
      )
    end
end
