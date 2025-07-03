class GeneralLedgersController < ApplicationController
  include Treasuries::Path

  before_action :set_entry_and_ledgers, only: %i[new create destroy edit update post autofill for_approval]

  def index
    @general_ledgers = GeneralLedger.all
  end

  def show
  end

  # GET /entries/:entry_id/ledger/new
  def new
    @ledger = @ledgers.new
  end

  def edit
    @ledger = @ledgers.find(params[:id])
  end

  def create
    @ledger = @ledgers.new(general_ledger_params)
    @ledger.description = @ledger.ledgerable.particulars
    @ledger.accountable_type = @entry.nonlife? ? "Nonlife::Treasury::Account" : "Treasury::Account"

    if @ledger.save
      # commented temporary WIP GeneralLedger accounts was made Polymorphic named accountable to accommodate
      # both life and nonlife ledger entries
      # unless @ledger.account.pfrs_account.nil?
        # if @ledger.ledgerable_type == 'Treasury::CashierEntry'
        # Pfrs::GenLedger.create!(ledgerable_type: @ledger.ledgerable_type, ledgerable_id: @ledger.ledgerable_id, transaction_date: @ledger.transaction_date, pfrs_ifrs_account_id: @ledger.account.pfrs_account.id, treasury_account_id: @ledger.account.id, entry_type: @ledger.ledger_type, amount: @ledger.amount)
        # end
      # end
      redirect_to entry_path, notice: "Entry added."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    @ledger = @ledgers.find(params[:id])

    if @ledger.update(general_ledger_params)
      redirect_to entry_path, notice: "Entry updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @ledger = @ledgers.find(params[:id])

    if @ledger.destroy
      redirect_to entry_path, alert: "Entry deleted.", status: :see_other
    end
  end

  def post
    begin
      ActiveRecord::Base.transaction do

        if @entry.update!(status: :posted)
          result = if cashier_entry?
                    handle_cashier_entry
                   elsif payment_receipt?
                    handle_payment_receipt
                   else
                    handle_voucher_entry
                   end
          @entry.general_ledgers.update_all(transaction_date: Date.current)

          redirect_to entry_path, notice: result
        end
      end
    rescue StandardError => e
      redirect_to entry_path, alert: "#{e.message}"
    end
  end

  def for_approval
    case params[:e_t]
    when "ce" then entry = "OR"
    when "cv" then entry = "check voucher"
    when "jv" then entry = "journal voucher"
    when "da" then entry = "debit advice"
    end

    unless entry == "debit advice"
      if !ledger_balance? || @ledgers.empty?
        return redirect_to entry_path, alert: "Unable to submit #{entry}, #{@ledgers.empty? ? "no entry." : "credit and debit total not equal."}"
      end

      # if params[:e_t] != "jv" and ((@ledgers.total_debit != @entry.total_amount) || (@ledgers.total_credit != @entry.total_amount))
      #   return redirect_to entry_path, alert: "Unable to submit #{entry}, credit and debit total not equal to total amount"
      # end
    end

    if @entry.update(status: :for_approval)
      redirect_to entry_path, notice: "#{entry} submitted for approval"
    end
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_entry_and_ledgers
    klass = case params[:e_t]
      when "da" then Accounting::DebitAdvice
      when "ce" then Treasury::CashierEntry
      when "cv" then Accounting::Check
      when "jv" then Accounting::Journal
      when "pr" then PaymentReceipt
    end

    @entry = klass.find(params[:entry_id])
    @ledgers = @entry.general_ledgers
    accounts_klass = @entry.nonlife? ? Nonlife::Treasury::Account : Treasury::Account
    @accounts = accounts_klass.child_accounts.order(:name)
  end
  # Only allow a list of trusted parameters through.
  def general_ledger_params
    params.require(:general_ledger).permit(:description, :accountable_id, :accountable_type, :sub_account_id, :amount, :ledger_type)
  end

  def cashier_entry?
    params[:e_t] == "ce"
  end

  def payment_receipt?
    params[:e_t] == "pr"
  end

  def journal?
    params[:e_t] == "jv"
  end

  def ledger_balance?
    @ledgers.total_debit == @ledgers.total_credit
  end

  def invalid_ledger_balance?
    !ledger_balance? || @ledgers.empty?
  end

  def handle_cashier_entry
    raise "Unable to submit Invoice, #{@ledgers.empty? ? "no entries." : "credit and debit total balanced."}" if invalid_ledger_balance?
    raise "Unable to submit Invoice, credit and debit total not equal to total amount" if @ledgers.total_debit != @entry.total_amount

    @entry.update(post_date: Date.today)
    
    unless @entry.entriable.instance_of?(Cooperative)
      if @entry.invoice_request_tracker.present?
        @entry.invoice_request_tracker.trackable.invoice_posted!

        if @entry.invoice_request_tracker.trackable.instance_of?(LifeInvoiceRequest)
          approved_batches = @entry.entriable.batches.where(insurance_status: [:approved, :reconsidered]).where(invoice_id: nil)
          approved_batches.update_all(invoice_id: @entry.id)
        end
      end
    end

    "Invoice posted!"
  end

  def handle_payment_receipt
    # raise "Please add an invoice first" if @entry.invoices.empty?
    raise "Unable to post receipt, #{@ledgers.empty? ? "no entries." : "credit and debit total balanced."}" if invalid_ledger_balance?
    # raise "Unable to post receipt, credit and debit total not equal to amount paid" if @ledgers.total_debit != @entry.amount

    if @entry.update(status: :posted, post_date: Date.today)
      with_requests = @entry.invoices.any? { |invoice| invoice.invoice_request_tracker.present? }
      life_requests = @entry.invoices.any? { |invoice| invoice.invoice_request_tracker&.trackable_type == "LifeInvoiceRequest" }

      if @entry.invoices.present? && with_requests
        PaymentService.new(@entry, current_user).post_payment if with_requests && life_requests
      end
    end

    "Collection receipt posted!"
  end

  # def post_remittance_payment
  #   PaymentService.new(@entry.entriable, current_user, @entry).post_payment
  # end

  def handle_voucher_entry
    @entry.update!(post_date: Date.current, certified_by: current_user.userable.id)
    post_voucher_request if @entry.voucher_request.present?
    "Voucher posted"
  end

  def post_voucher_request
    @entry.voucher_request.update!(status: :posted)

    case @entry.voucher_request.requestable
    when Claims::ProcessClaim
      @entry.voucher_request.requestable.process_tracks.create!(
        route_id: 14,
        user_id: current_user.id,
      )
    when Accounting::DebitAdvice
      @entry.voucher_request.requestable.journal_entries.create!(journal: @entry)
    end
  end

  # def ledger_validation(entry)
  #   if (@ledgers.total_debit != @ledgers.total_credit) || @ledgers.empty?
  #     return redirect_to entry_path, alert: "Unable to submit #{entry}, #{@ledgers.empty? ? 'no entry.' : 'credit and debit total not equal.'}"
  #   end

  #   if params[:e_t] != 'jv' and ((@ledgers.total_debit != @entry.total_amount) || (@ledgers.total_credit != @entry.total_amount))
  #     return redirect_to entry_path, alert: "Unable to submit #{entry}, credit and debit total not equal to total amount"
  #   end
  # end

end
