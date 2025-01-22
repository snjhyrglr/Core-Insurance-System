class PaymentReceiptsController < ApplicationController
  before_action :set_payment_receipt, only: %i[ show edit update destroy ]

  # GET /payment_receipts
  def index
    @payment_receipts = PaymentReceipt.all
  end

  # GET /payment_receipts/1
  def show
  end

  # GET /payment_receipts/new
  def new
    @payment = Payment.find(params[:payment])
    @payment_receipt = @payment.build_payment_receipt(receipt_date: Date.today, amount: @payment.amount)
  end

  # GET /payment_receipts/1/edit
  def edit
  end

  # POST /payment_receipts
  def create
    @payment_receipt = PaymentReceipt.new(payment_receipt_params)

    if @payment_receipt.save
      @payment_receipt.payment.payable.paid! if @payment_receipt.accepted?
      redirect_to @payment_receipt, notice: "Payment receipt was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /payment_receipts/1
  def update
    if @payment_receipt.update(payment_receipt_params)
      redirect_to @payment_receipt, notice: "Payment receipt was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /payment_receipts/1
  def destroy
    @payment_receipt.destroy
    redirect_to payment_receipts_url, notice: "Payment receipt was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_payment_receipt
      @payment_receipt = PaymentReceipt.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def payment_receipt_params
      params.require(:payment_receipt).permit(:invoice_id, :payment_id, :status, :receipt_date, :amount)
    end
end
