class AgreementRequestsController < ApplicationController
  before_action :set_agreement_request, only: %i[ show edit update destroy ]

  # GET /agreement_requests
  def index
    @agreement_requests = AgreementRequest.all
  end

  # GET /agreement_requests/1
  def show
  end

  # GET /agreement_requests/new
  def new
    @cooperative = Cooperative.find(params[:p])
    @agreement_request = AgreementRequest.new
    @agreement_request.cooperative = @cooperative unless @cooperative.nil?
  end

  # GET /agreement_requests/1/edit
  def edit
  end

  # POST /agreement_requests
  def create
    @agreement_request = AgreementRequest.new(agreement_request_params)
    @agreement_request.user = current_user
    @agreement_request.status = :pending 

    if @agreement_request.save
      redirect_to request.referer, notice: "Agreement request was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /agreement_requests/1
  def update
    if @agreement_request.update(agreement_request_params)
      redirect_to agreement_requests, notice: "Agreement request was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /agreement_requests/1
  def destroy
    @agreement_request.destroy
    redirect_to agreement_requests_url, notice: "Agreement request was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_agreement_request
      @agreement_request = AgreementRequest.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def agreement_request_params
      params.require(:agreement_request).permit(:cooperative_id, :plan_id, :user_id, :status)
    end
end
