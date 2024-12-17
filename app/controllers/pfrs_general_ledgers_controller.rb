class PfrsGeneralLedgersController < ApplicationController
  before_action :set_pfrs_general_ledger, only: %i[ show edit update destroy ]

  # GET /pfrs_general_ledgers
  def index
    @pfrs_general_ledgers = PfrsGeneralLedger.all
  end

  # GET /pfrs_general_ledgers/1
  def show
  end

  # GET /pfrs_general_ledgers/new
  def new
    @pfrs_general_ledger = PfrsGeneralLedger.new
  end

  # GET /pfrs_general_ledgers/1/edit
  def edit
  end

  # POST /pfrs_general_ledgers
  def create
    @pfrs_general_ledger = PfrsGeneralLedger.new(pfrs_general_ledger_params)

    if @pfrs_general_ledger.save
      redirect_to @pfrs_general_ledger, notice: "Pfrs general ledger was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /pfrs_general_ledgers/1
  def update
    if @pfrs_general_ledger.update(pfrs_general_ledger_params)
      redirect_to @pfrs_general_ledger, notice: "Pfrs general ledger was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /pfrs_general_ledgers/1
  def destroy
    @pfrs_general_ledger.destroy
    redirect_to pfrs_general_ledgers_url, notice: "Pfrs general ledger was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_pfrs_general_ledger
      @pfrs_general_ledger = PfrsGeneralLedger.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def pfrs_general_ledger_params
      params.require(:pfrs_general_ledger).permit(:ledgerable_id, :ledgerable_type, :account_id, :particulars, :ledger_type, :amount, :transaction_date)
    end
end
