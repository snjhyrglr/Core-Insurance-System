class PaymentReceiptsController < ApplicationController
  before_action :set_payment_receipt, only: %i[ show edit update destroy upload_payment render_payment_uploader post_payment new_invoices add_invoices remove_invoice cancel]

  # GET /payment_receipts
  def index
    @q = PaymentReceipt.ransack(params[:q])
    @branch = Branch.find(params[:branch_id]) if params[:branch_id].present?
    @payment_receipts = @q.result.order(created_at: :desc)
                        .by_branch(@branch)
                        .by_status(params[:status])

    @payment_receipts = if params[:life].present?
                          @payment_receipts.life
                        elsif params[:nonlife].present?
                          @payment_receipts.nonlife
                        else
                          @payment_receipts
                        end

    @payment_receipts = @payment_receipts.by_status(params[:status])
  end

  def reindex
    PaymentReceipt.reindex!

    redirect_back(fallback_location: payment_receipts_path, notice: "Payment receipts reindexed.")
  end

  def show
  @payment_receipt = PaymentReceipt.find(params[:id])
  @ledgers = @payment_receipt.general_ledgers

  respond_to do |format|
    format.html
    format.pdf do

      action = params[:action_type] || 'download'

      case action
      when 'download'
        pdf = DownloadableReceiptPdf.new(@payment_receipt, view_context, request.host_with_port)
        send_data pdf.render,
          filename: "downloadable_receipt_#{@payment_receipt.id}.pdf",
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
    @payment_receipt = PaymentReceipt.new(receipt_no: PaymentReceipt.last_or_series(current_user.userable.branch))
    @payors          = (Cooperative.all.select(:id, :name) + Payee.all.select(:id, :name)).sort_by(&:name)
    @invoices        = Treasury::CashierEntry.where(id: params[:entry_ids])
    @product_type    = params[:life].present? ? :life : :nonlife
    @coop            = @invoices.first&.coop
    @address         = @invoices.first&.address
    @bank_accounts   = @product_type == :nonlife ? Nonlife::Treasury::Account.bank_accounts : Treasury::Account.bank_accounts
    @fao             = @invoices.first&.fao&.upcase
  end

  # POST /payment_receipts
  def create
    @product_type                     = params[:payment_receipt][:product_type]
    @payment_receipt                  = PaymentReceipt.new(payment_receipt_params)
    @invoices                         = Treasury::CashierEntry.where(id: params[:payment_receipt][:invoice_ids].split(" "))
    @payment_receipt.accountable_type = @product_type == 'nonlife' ? "Nonlife::Treasury::Account" : "Treasury::Account"
    @payment_receipt.creator          = current_user
    @payment_receipt.branch           = current_user.userable.branch
    @product_type                     = params[:payment_receipt][:product_type].to_sym
    @payment_receipt.product_category = @product_type  # @invoices.first.product_category
    @payment_receipt.vatable          = @invoices.first.present? ? @invoices.first.vatable : payment_receipt_params[:vatable]
    @payment_receipt.payor            = @invoices.first.present? ? @invoices.first.payor_name : payment_receipt_params[:payor]
    # @payment_receipt.payor_address  = @invoices.first.nonlife? ? @invoices.first.entriable.get_address : @invoices.first.coop.get_address
    # @payment_receipt.payor_tin      = @invoices.first.payor_tin
    if @payment_receipt.save
      @invoices.each do |invoice|
        Treasury::InvoiceReceipt.create!(invoice: invoice, payment_receipt: @payment_receipt)
      end

      redirect_to @payment_receipt, notice: "Collection Receipt created."
    else
      @coop            = @invoices.first&.coop
      @address         = @invoices.first&.address
      @payors          = (Cooperative.all.select(:id, :name) + Payee.all.select(:id, :name)).sort_by(&:name)
      @bank_accounts   = @product_type == :nonlife ? Nonlife::Treasury::Account.bank_accounts : Treasury::Account.bank_accounts
      @fao             = @invoices.first&.fao&.upcase

      render :new, status: :unprocessable_entity
    end
  end

  # GET /payment_receipts/1/edit
  def edit
    @invoices = @payment_receipt.invoices
    @payors          = (Cooperative.all.select(:id, :name) + Payee.all.select(:id, :name)).sort_by(&:name)
    @coop            = @invoices.first&.coop
    @address         = @invoices.first&.address
    @bank_accounts   = @payment_receipt.nonlife?  ? Nonlife::Treasury::Account.bank_accounts : Treasury::Account.bank_accounts
    @fao             = @invoices.first&.fao&.upcase
  end

  # PATCH/PUT /payment_receipts/1
  def update
    @payors                 = (Cooperative.all.select(:id, :name) + Payee.all.select(:id, :name)).sort_by(&:name)
    @payment_receipt.editor = current_user
    @invoices               = @payment_receipt.invoices
    @coop                   = @invoices.first&.coop
    @address                = @invoices.first&.address

    if @payment_receipt.update(payment_receipt_params)
      redirect_to @payment_receipt, notice: "Payment receipt was successfully updated.", status: :see_other
    else
      @bank_accounts = @payment_receipt.nonlife? ? Nonlife::Treasury::Account.bank_accounts : Treasury::Account.bank_accounts
      @fao             = @invoices.first&.fao&.upcase
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /payment_receipts/1
  def destroy
    @payment_receipt.destroy
    redirect_to payment_receipts_url, notice: "Payment receipt was successfully destroyed.", status: :see_other
  end

  def remove_invoice
    @invoice = Treasury::CashierEntry.find(params[:invoice_id])
    @payment_receipt.invoices.delete(@invoice)

    redirect_to @payment_receipt, notice: "Invoice #{@invoice.or_no} removed from collection receipt.", status: :see_other
  end

  def cancel
    is_return = params[:is_return] == "true" ? true : false

    ActiveRecord::Base.transaction do
      if is_return
        @payment_receipt.update(status: :pending, post_date: nil, editor: current_user)
      else
        if @payment_receipt.update(status: :cancelled, cancelled_date: Date.today, editor: current_user)
          @payment_receipt.invoice_receipts.destroy_all
        end
      end

      cancel_payment
      @payment_receipt.general_ledgers.update_all(transaction_date: nil)
    end

    redirect_to @payment_receipt, alert: "Collection receipt #{is_return ? 'returned' : 'cancelled'}.", status: :see_other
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

  # def post_payment
  #   return redirect_to @payment_receipt, alert: "Please add an invoice first" if @payment_receipt.invoices.empty?

  #   if @payment_receipt.update(status: :posted, post_date: Date.today)
  #     tracker = @payment_receipt.invoices.first.invoice_request_tracker
  #     PaymentService.new(@payment_receipt, current_user).post_payment if tracker.present? && tracker.trackable_type == "LifeInvoiceRequest"
  #   end

  #   redirect_to @payment_receipt, notice: "Collection receipt posted!"
  # end

  def new_invoices
    @invoices = Treasury::CashierEntry.posted.without_receipts.by_branch(current_user.userable.branch)
  end

  def add_invoices
    @invoices = Treasury::CashierEntry.where(id: params[:payment_receipt][:invoices])
    @payment_receipt.invoices << @invoices

    if @payment_receipt.save!
      redirect_to @payment_receipt, notice: "Invoices added!"
    else
      redirect_to  @payment_receipt, alert: "Failed to add invoices"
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
      :fao, :payor, :vatable, :payor_address, :payment_id, :status, :receipt_date, :amount, :receipt_no, :accountable_id, :particulars, :cash,
      :check, :deposit_date, invoice_ids: []
    )
  end

  def cancel_payment
    tracker = @payment_receipt.invoices.first&.invoice_request_tracker
    PaymentService.new(@payment_receipt, current_user).cancel_payment if tracker.present? && tracker.trackable_type == "LifeInvoiceRequest"
  end
end
