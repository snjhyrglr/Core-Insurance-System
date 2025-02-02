class Nonlife::Treasury::AccountsController < ApplicationController
  before_action :set_nonlife_treasury_account, only: %i[ show edit update destroy ]

  # GET /nonlife/treasury/accounts
  def index
    @nonlife_treasury_accounts = Nonlife::Treasury::Account.all
  end

  # GET /nonlife/treasury/accounts/1
  def show
  end

  # GET /nonlife/treasury/accounts/new
  def new
    @nonlife_treasury_account = Nonlife::Treasury::Account.new
  end

  # GET /nonlife/treasury/accounts/1/edit
  def edit
  end

  # POST /nonlife/treasury/accounts
  def create
    @nonlife_treasury_account = Nonlife::Treasury::Account.new(nonlife_treasury_account_params)

    if @nonlife_treasury_account.save
      redirect_to @nonlife_treasury_account, notice: "Account was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /nonlife/treasury/accounts/1
  def update
    if @nonlife_treasury_account.update(nonlife_treasury_account_params)
      redirect_to @nonlife_treasury_account, notice: "Account was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /nonlife/treasury/accounts/1
  def destroy
    @nonlife_treasury_account.destroy
    redirect_to nonlife_treasury_accounts_url, notice: "Account was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_nonlife_treasury_account
      @nonlife_treasury_account = Nonlife::Treasury::Account.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def nonlife_treasury_account_params
      params.require(:nonlife_treasury_account).permit(:name, :account_type, :code)
    end
end
