class Treasury::PfrsAccountsController < ApplicationController
  before_action :set_treasury_pfrs_account, only: %i[ show edit update destroy ]

  # GET /treasury/pfrs_accounts
  def index
    @treasury_pfrs_accounts = Treasury::PfrsAccount.all
  end

  # GET /treasury/pfrs_accounts/1
  def show
  end

  # GET /treasury/pfrs_accounts/new
  def new
    @treasury_pfrs_account = Treasury::PfrsAccount.new
  end

  # GET /treasury/pfrs_accounts/1/edit
  def edit
  end

  # POST /treasury/pfrs_accounts
  def create
    @treasury_pfrs_account = Treasury::PfrsAccount.new(treasury_pfrs_account_params)

    if @treasury_pfrs_account.save
      redirect_to @treasury_pfrs_account, notice: "Pfrs account was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /treasury/pfrs_accounts/1
  def update
    if @treasury_pfrs_account.update(treasury_pfrs_account_params)
      redirect_to @treasury_pfrs_account, notice: "Pfrs account was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /treasury/pfrs_accounts/1
  def destroy
    @treasury_pfrs_account.destroy
    redirect_to treasury_pfrs_accounts_url, notice: "Pfrs account was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_treasury_pfrs_account
      @treasury_pfrs_account = Treasury::PfrsAccount.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def treasury_pfrs_account_params
      params.require(:treasury_pfrs_account).permit(:name, :account_type, :code, :parent_code, :children)
    end
end
