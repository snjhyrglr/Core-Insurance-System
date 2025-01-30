class Payments::EntriesController < ApplicationController
  before_action :set_payment_and_entries, only: %i[new create show edit update cancel]

  def index
  end

  def show
    @entry = @entries.find(params[:id])
    @ledgers = @entry.general_ledgers
    @bills = @entry.bills
    @payments = @entry.group_remit.payments.where.not(status: [:rejected, :for_initialize])
    @back_url = case params[:origin]
                when 'index'
                  treasury_cashier_entries_path
                when 'for_approval'
                  for_approval_index_treasury_cashier_entries_path
                else
                  if @payment.payable.is_old_process?
                    payment_path(@payment)
                  else
                    group_remit = @payment.payable
                    if group_remit.instance_of?(Remittance)
                      coop_agreement_group_remit_path(group_remit.agreement, group_remit)
                    else
                      group_remit
                    end
                  end
                end
  end

  def new
    @e_type = params[:type] if params[:type].present?
    last_series = Treasury::CashierEntry.all.present? ? Treasury::CashierEntry.last.or_no.to_i + 1 : 1
    @entry = @entries.new(or_no: last_series, or_date: Date.today)
    @payment_type = @payment.plan.acronym.downcase.include?("gyrt") ? "GYRT" : @payment.plan.acronym
  end

  def create
    @entry = @entries.new(entry_params.merge(employee: current_user.userable, insurance: true))
    @entry.group_remit = @payment.payable if @payment.payable.is_a?(LoanInsurance::GroupRemit) || @payment.payable.is_a?(GroupRemit)
    @entry.branch = current_user.userable.branch
    @entry.coop_branch = @payment.payable.coop_branch
    @payment_type = @payment.plan.acronym.downcase.include?("gyrt") ? "GYRT" : @payment.plan.acronym
    @entry.set_net_amount

    if @entry.save
      if entry_params[:request_id].present?
        if @entry.group_remit.present?
          req = LifeInvoiceRequest.find(entry_params[:request_id])
          req.invoice_issued!

          InvoiceRequestTracker.create(trackable: req, invoice: @entry)
        end
      end
      redirect_to payment_entry_path(@payment, @entry), notice: "OR added"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @entry = @entries.find(params[:id])
  end

  def update
    @entry = @entries.find(params[:id])

    if @entry.update(entry_params)
      @entry.set_net_amount

      redirect_to payment_entry_path(@payment, @entry), notice: "OR updated"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def cancel
    @entry = @entries.find(params[:id])
    @entry.cancelled!
    @entry.update(cancelled_date: Date.today)
    @entry.general_ledgers.update_all(transaction_date: nil)
    @entry.invoice_request_tracker.trackable.invoice_cancelled! if @entry.invoice_request_tracker.present?

    redirect_to payment_entry_path(@payment, @entry), notice: "OR cancelled"
  end

  private

  def entry_params
    params.require(:treasury_cashier_entry)
          .permit(:withholding_tax, :request_id, :cash, :check, :view_agent, :view_plan, :plan_id, :vatable, :vatable_amount, :vat_exempt, :zero_rated,
                  :vat, :particulars, :deposit, :service_fee, :branch_id,:unuse, :dummy_payee, :dummy_entry_type, :or_no,
                  :or_date, :treasury_account_id, :amount,
                  general_ledgers_attributes: [:account_id, :amount, :ledger_type, :id, :_destroy])
  end

  def set_payment_and_entries
    if params[:type].present?
      @group_remit = GroupRemit.find(params[:payment_id])
      @payment = @group_remit.payments.find_by(status: :for_initialize)
    else
      @payment = Payment.find(params[:payment_id])
    end

    @entries = @payment.entries
  end
end
