class LppiProposalsController < ApplicationController
  before_action :set_lppi_proposal, only: %i[ show edit update destroy ]

  # GET /lppi_proposals
  def index
    @lppi_proposals = LppiProposal.all
  end

  # GET /lppi_proposals/1
  def show
  end

  # GET /lppi_proposals/new
  def new
    @lppi_proposal = LppiProposal.new
  end

  # GET /lppi_proposals/1/edit
  def edit
  end

  # POST /lppi_proposals
  def create
    @lppi_proposal = LppiProposal.new(lppi_proposal_params)

    @lppi_proposal.get_life_net_rate
    @lppi_proposal.creator = current_user.userable
    binding.pry
    if @lppi_proposal.save
      redirect_to @lppi_proposal, notice: "Lppi proposal was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /lppi_proposals/1
  def update
    if @lppi_proposal.update(lppi_proposal_params)
      redirect_to @lppi_proposal, notice: "Lppi proposal was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /lppi_proposals/1
  def destroy
    @lppi_proposal.destroy
    redirect_to lppi_proposals_url, notice: "Lppi proposal was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_lppi_proposal
      @lppi_proposal = LppiProposal.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def lppi_proposal_params
      params.require(:lppi_proposal).permit(:cooperative_id, :with_overage, :with_tpd, :with_adb, :with_add, :regular_rate, :total_regular_rate, :creator_id, :creator_type, :editor_id, :editor_type, :coop_comm_regular)
    end
end
