class PaymentReceiptsController < ApplicationController
  before_action :set_payment_receipt, only: %i[ show edit update destroy upload_payment render_payment_uploader]

  # GET /payment_receipts
  def index
    @payment_receipts = PaymentReceipt.all
  end

  def show
  @payment_receipt = PaymentReceipt.find(params[:id])
  respond_to do |format|
    format.html
    format.pdf do

      action = params[:action_type] || 'download'

      case action
      when 'download'
        pdf = PaymentReceiptPdf.new(@payment_receipt, view_context, request.host_with_port)
        send_data pdf.render,
          filename: "payment_receipt_#{@payment_receipt.id}.pdf",
          type: 'application/pdf',
          disposition: 'inline'

      when 'print'
        pdf = PrintableReceiptPdf.new(@payment_receipt, view_context, request.host_with_port)
        send_data pdf.render,
          filename: "printable_receipt_#{@payment_receipt.id}.pdf",
          type: 'application/pdf',
          disposition: 'inline'
      end
    end
  end
end

  # GET /payment_receipts/new
  def new
    # @payment = Payment.find(params[:payment])
    @payment_receipt = PaymentReceipt.new
  end

  # GET /payment_receipts/1/edit
  def edit
  end

  # POST /payment_receipts
  def create
    @payment_receipt = PaymentReceipt.new(payment_receipt_params)
    @invoice = Treasury::CashierEntry.find(payment_receipt_params[:invoice_id]) if payment_receipt_params[:invoice_id].present?

    if @payment_receipt.save
      if @invoice.present?
        ActiveRecord::Base.transaction do
          Treasury::InvoiceReceipt.create!(invoice: @invoice, payment_receipt: @payment_receipt)

          if @invoice.invoice_request_tracker.present? && @invoice.invoice_request_tracker.trackable_type == "LifeInvoiceRequest"
            PaymentService.new(@invoice, current_user).post_payment
          end
        end
      end

      redirect_to @invoice, notice: "Collection Receipt created."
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
      params.require(:payment_receipt).permit(:payment_id, :status, :receipt_date, :amount, :receipt_no, :account_id, :particulars, :invoice_id, :cash, :check)
    end
end
