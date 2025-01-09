class LinkedPfrsAccountsController < ApplicationController
  def new
    klass = params[:atype].constantize
    @account = klass.find(params[:aid])
    @linked_account = LinkedPfrsAccount.new
  end

  def create
    klass = linked_account_params[:atype].constantize
    @account = klass.find(linked_account_params[:aid])
    @linked_account = @account.linked_accounts.new(linked_account_params)

    redirect_to @account, notice: "Accounts linked" if @linked_account.save!
  end

  def update
    
  end

  def destroy
  end

  private
  # Only allow a list of trusted parameters through.
  def linked_account_params
    params.require(:linked_pfrs_account).permit(:pfrs_account_id, :account_id, :atype, :aid)
  end
end
