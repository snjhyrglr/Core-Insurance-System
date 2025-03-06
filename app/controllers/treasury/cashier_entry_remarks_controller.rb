class Treasury::CashierEntryRemarksController < ApplicationController
  before_action :set_invoice, only: [:new, :create, :index]

  def index
    @remarks = @invoice.remarks
  end

  def new
    @remark = @invoice.remarks.new
  end

  def create
    @remark = @invoice.remarks.new(remark_params)
    @remark.user = current_user

    if @remark.save
      @invoice.for_cancellation!
      redirect_to treasury_cashier_entry_remarks_path(@invoice), alert: 'Invocie sent for cancellation'
    else
      render :new
    end
  end

  private

  def remark_params
    params.require(:remark).permit(:remark)
  end

  def set_invoice
    @invoice = Treasury::CashierEntry.find(params[:cashier_entry_id])
  end
end
