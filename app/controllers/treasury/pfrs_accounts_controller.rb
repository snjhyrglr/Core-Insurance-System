class Treasury::PfrsAccountsController < ApplicationController
  include Treasuries::Ledgerable

  before_action :set_account, only: %i[ show edit update destroy ]

  # GET /treasury/pfrs_accounts
  def index
    @q = Treasury::PfrsAccount.order(:code).ransack(params[:q])
    @accounts = @q.result(distinct: true)
  end

  # GET /treasury/pfrs_accounts/1
  def show
    # concerns/treasuries/ledgerable.rb
    set_dates
    set_ledger_and_pagy
    compute_balance

    if params[:download_csv] == 'true'
      @account.general_ledgers.to_csv(current_user.userable.id, @account.id, params[:date_from], params[:date_to])
      flash.now[:notice] = "CSV will be generated and will be ready for download once done"
    elsif params[:download_pdf] == 'true'
      @account.general_ledgers.to_pdf(current_user.userable.id, @account.id, params[:date_from], params[:date_to])
      flash.now[:notice] = "PDF will be generated and will be ready for download once done"
    end
  end

  # GET /treasury/pfrs_accounts/new
  def new
    @account = Treasury::PfrsAccount.new
  end

  # GET /treasury/pfrs_accounts/1/edit
  def edit
  end

  # POST /treasury/pfrs_accounts
  def create
    @account = Treasury::PfrsAccount.new(account_params)

    if @account.save
      redirect_to @account, notice: "Pfrs account was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /treasury/pfrs_accounts/1
  def update
    if @treasury_pfrs_account.update(account_params)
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
    def set_account
      @account = Treasury::PfrsAccount.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def account_params
      params.require(:treasury_pfrs_account)
            .permit(:name, :account_type, :code, :parent_code, :children)
    end
end
