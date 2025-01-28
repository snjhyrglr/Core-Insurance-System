class Pfrs::IfrsAccountsController < ApplicationController
  before_action :set_pfrs_ifrs_account, only: %i[ show edit update destroy ]

  # GET /pfrs/ifrs_accounts
  def index
    @pfrs_ifrs_accounts = Pfrs::IfrsAccount.all
  end

  # GET /pfrs/ifrs_accounts/1
  def show
  end

  # GET /pfrs/ifrs_accounts/new
  def new
    @pfrs_ifrs_account = Pfrs::IfrsAccount.new
  end

  # GET /pfrs/ifrs_accounts/1/edit
  def edit
  end

  # POST /pfrs/ifrs_accounts
  def create
    @pfrs_ifrs_account = Pfrs::IfrsAccount.new(pfrs_ifrs_account_params)

    if @pfrs_ifrs_account.save
      redirect_to pfrs_ifrs_accounts_path, notice: "Ifrs account was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /pfrs/ifrs_accounts/1
  def update
    if @pfrs_ifrs_account.update(pfrs_ifrs_account_params)
      redirect_to pfrs_ifrs_accounts_path, notice: "Ifrs account was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /pfrs/ifrs_accounts/1
  def destroy
    @pfrs_ifrs_account.destroy
    redirect_to pfrs_ifrs_accounts_url, notice: "Ifrs account was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_pfrs_ifrs_account
      @pfrs_ifrs_account = Pfrs::IfrsAccount.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def pfrs_ifrs_account_params
      params.require(:pfrs_ifrs_account).permit(:name, :code, :account_type)
    end
end
