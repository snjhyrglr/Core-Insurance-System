class PaymentReceiptRemarksController < ApplicationController
  before_action :set_invoice, only: [:new, :create, :index]

  def index
    @remarks = @payment_receipt.remarks
  end

  def new
    @remark = @payment_receipt.remarks.new
  end

  def create
    @remark = @payment_receipt.remarks.new(remark_params)
    @remark.user = current_user

    if @remark.save
      @payment_receipt.for_cancellation!
      redirect_to payment_receipt_remarks_path(@payment_receipt), alert: 'Receipt sent for cancellation'
    else
      render :new
    end
  end

  private

  def remark_params
    params.require(:remark).permit(:remark)
  end

  def set_invoice
    @payment_receipt = PaymentReceipt.find(params[:payment_receipt_id])
  end
end
