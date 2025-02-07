class PaymentReceiptsController < ApplicationController
  before_action :set_payment_receipt, only: %i[ show edit update destroy upload_payment render_payment_uploader]

  # GET /payment_receipts
  def index
    @q = PaymentReceipt.ransack(params[:q])
    @payment_receipts = @q.result
  end

  # GET /payment_receipts/1
  def show
    @payment_receipt = PaymentReceipt.find(params[:id])

    respond_to do |format|
      format.html # Standard HTML response
      format.pdf do
        pdf = PaymentReceiptPdf.new(@payment_receipt, view_context, request.host_with_port)
        send_data pdf.render,
          filename: "payment_receipt_#{@payment_receipt.id}.pdf",
          type: 'application/pdf',
          disposition: 'inline'
      end
    end
  end

  # GET /payment_receipts/new
  def new
    # @payment = Payment.find(params[:payment])
    @payment_receipt = PaymentReceipt.new

    if params[:invoice_id].present?
      @invoice = Treasury::CashierEntry.find(params[:invoice_id])
      @request = @invoice.invoice_request_tracker.trackable if @invoice.invoice_request_tracker.present?
      @bank_accounts = @invoice.nonlife_insurance? ? Nonlife::Treasury::Account.bank_accounts : Treasury::Account.bank_accounts
    end
  end

  # GET /payment_receipts/1/edit
  def edit
  end

  # POST /payment_receipts
  def create
    @payment_receipt = PaymentReceipt.new(payment_receipt_params)
    @invoice = Treasury::CashierEntry.find(payment_receipt_params[:invoice_id]) if payment_receipt_params[:invoice_id].present?
    @request = @invoice.invoice_request_tracker.trackable if @invoice.invoice_request_tracker.present?
    @payment_receipt.accountable_type = @invoice.nonlife_insurance? ? "Nonlife::Treasury::Account" : "Treasury::Account"

    if @payment_receipt.save
      if @invoice.present?
        ActiveRecord::Base.transaction do
          Treasury::InvoiceReceipt.create!(invoice: @invoice, payment_receipt: @payment_receipt)
          PaymentService.new(@invoice, current_user).post_payment if @request.instance_of?(LifeInvoiceRequest)
        end
      end

      redirect_to @invoice, notice: "Collection Receipt created."
    else
      @bank_accounts = @invoice.nonlife_insurance? ? Nonlife::Treasury::Account.bank_accounts : Treasury::Account.bank_accounts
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

  def render_payment_uploader
    @invoice = Treasury::CashierEntry.find(params[:invoice_id])
  end

  def upload_payment
    @invoice = Treasury::CashierEntry.find(params[:invoice_id])

    if params[:file].nil?
      return redirect_to @invoice, alert: "Please attach proof of payment"
    end

    @payment = Payment.find_or_initialize_by(payable: @payment_receipt)
    @payment.receipt = params[:file]
    @payment.amount = @payment_receipt.amount

    respond_to do |format|
      if @payment.save
        # @group_remit.update(status: :payment_verification)
        format.html { redirect_to @invoice, notice: "Proof of payment uploaded" }
      else
        format.html { redirect_to @invoice, alert: "Invalid file. Allowed file types: jpg, jpeg, png and pdf" }
      end
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_payment_receipt
      @payment_receipt = PaymentReceipt.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def payment_receipt_params
      params.require(:payment_receipt).permit(
        :payment_id, :status, :receipt_date, :amount, :receipt_no, :accountable_id, :particulars, :invoice_id, :cash,
        :check, :deposit_date
      )
    end
end
