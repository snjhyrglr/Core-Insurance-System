class Treasury::CashierEntriesController < ApplicationController
  before_action :set_entry, only: %i[ show edit update cancel return_to_pending download print commission_breakdown]
  before_action :set_entriables, only: %i[ new create edit update]

  def index
    set_index_variables
    # @entry = Treasury::CashierEntry.new
    # @q = index_entries.ransack(params[:q])
    @entries = Treasury::CashierEntry.all
    @entries = @entries.without_receipts if params[:without_pr] == 'true'

    # Convert date range from params
    date_from        = Date.parse(params[:date_from]) rescue nil
    date_to          = Date.parse(params[:date_to]) rescue nil

    filters = []
    filters << "or_date >= #{date_from.iso8601.inspect}" if date_from
    filters << "or_date <= #{date_to.iso8601.inspect}" if date_to

    # Handle product category filters
    product_category = params[:product_category].presence
    filters << "product_category = #{product_category.to_i}" if product_category.present? && product_category != 'All'

    filters << "employee_id = #{@employee.id}" if @employee.present?
    filters << "branch_id = #{current_user.userable.branch.id}" if current_user.present? && !current_user.head?

    # Add posted status filter when without_pr is true
    if params[:without_pr] == 'true'
      posted_status = Treasury::CashierEntry.statuses[:posted]
      filters << "status = #{posted_status}"
    end

    # Handle status filter with safety check (but not if we already added posted filter above)
    if @status.present? && params[:without_pr] != 'true'
      status_enum_value = Treasury::CashierEntry.statuses[@status.to_s]
      filters << "status = #{status_enum_value}" if status_enum_value.present?
    end

    filter_string = filters.join(' AND ')

    # Debug logging (remove in production)
    Rails.logger.info "Meilisearch filters: #{filter_string}" if filter_string.present?

    # Handle empty search explicitly
    search_term = params[:search].present? ? params[:search] : '*'

    @entries = @entries.pagy_search(search_term, sort: ['or_date:desc'], filter: filter_string)
    @pagy, @entries = pagy_meilisearch(@entries, items: 20)
  end

  def show
    @coop = @entry.entriable
    @ledgers = @entry.general_ledgers
    @payments = @entry.payment_receipts
    @bills = @entry.bills
    @req = @entry.invoice_request_tracker.trackable if @entry.nonlife? && @entry.invoice_request_tracker.present?

    respond_to do |format|
      format.html
      format.pdf do
        action = params[:action_type] || 'download'

        case action
        when 'download'
          pdf = DownloadableInvoicePdf.new(@entry, view_context, request.host_with_port)
          send_data pdf.render,
            filename: "downloadable_invoice_#{@entry.id}.pdf",
            type: 'application/pdf',
            disposition: 'inline'

        when 'print'
          pdf = PrintableInvoicePdf.new(@entry, view_context, request.host_with_port)
          send_data pdf.render,
            filename: "printable_invoice_#{@entry.id}.pdf",
            type: 'application/pdf',
            disposition: 'inline'
        end
      end
    end
  end

  def new
    if params[:req_id].present?
      @life_invoice_request = LifeInvoiceRequest.find(params[:req_id])
      @group_remit          = @life_invoice_request.invoicable.group_remit
      @amount               = @group_remit.get_approved_premiums_without_ors
      @service_fee          = @group_remit.coop_commission_without_ors
      @other_fees           = @group_remit.try(:unused_premium_without_ors) || 0
      @deposit              = @group_remit.invoice_form_net_premium
    end

    @entry = Treasury::CashierEntry.new(
      or_no:        Treasury::CashierEntry.last_or_series(current_user.userable.branch),
      or_date:      Date.today,
      particulars:  @group_remit.present? ? @group_remit.agreement.plan.name : nil
    )
    # group_remit_id = params[:gr_id]

    if params[:nl_id].present?
      @nl_request     = Nonlife::InvoiceRequest.find(params[:nl_id])
      @entry.vatable  = true if @nl_request.vat > 0
      @amount         = @nl_request&.amount
      @deposit        = @nl_request&.amount
    end
  end

  def create
    @entry        = Treasury::CashierEntry.new(entry_params)
    @entry.branch = current_user.userable.branch
    @req_id       = entry_params[:req_id]
    @nl_id        = entry_params[:nl_id]

    if @nl_id.present?
      @nl_request    = Nonlife::InvoiceRequest.find(@nl_id)
      @entry.vatable = true if @nl_request.vat > 0
      @amount        = @nl_request&.amount
      @deposit       = @nl_request&.amount
    elsif @req_id.present?
      @life_invoice_request = LifeInvoiceRequest.find(@req_id)
      @group_remit          = @life_invoice_request.invoicable.group_remit
      @entry.coop_branch    = @group_remit.coop_branch
      @amount               = @group_remit.get_approved_premiums_without_ors
      @service_fee          = @group_remit.coop_commission_without_ors
      @other_fees           = @group_remit.try(:unused_premium_without_ors) || 0
      @deposit              = @group_remit.invoice_form_net_premium
    end

    if @entry.save
      req = @nl_request || @life_invoice_request

      if req.present?
        req.invoice_issued!
        InvoiceRequestTracker.create(trackable: req, invoice: @entry)
      end

      redirect_to @entry, notice: 'Invoice created!'
    else
      set_select_options(@entry.entriable) if @entry.entriable_type == 'Cooperative'
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @group_remit = @entry.entriable if ['LoanInsurance::GroupRemit', 'GroupRemit'].include?(@entry.entriable_type)
    @life_invoice_request = @entry.invoice_request_tracker&.trackable

    set_select_options(@entry.entriable) if @entry.entriable_type == 'Cooperative'

    if @entry.for_nonlife?
      @nl_request = @entry.entriable
    end
  end

  def update
    @group_remit = @entry.entriable if ['LoanInsurance::GroupRemit', 'GroupRemit'].include?(@entry.entriable_type)
    @life_invoice_request = @entry.invoice_request_tracker&.trackable

    if @entry.update(entry_params)
      @entry.set_net_amount

      redirect_to @entry, notice: 'Entry updated'
    else
      set_select_options(@entry.entriable) if @entry.entriable_type == 'Cooperative'

      render :edit, status: :unprocessable_entity
    end
  end

  def for_cancellation
    @entry.update(status: :for_cancellation)
    redirect_to treasury_cashier_entry_path(@entry), alert: 'Invoice sent for cancellation'
  end

  def cancel
    is_return = params[:is_return] == 'true' ? true : false

    ActiveRecord::Base.transaction do
      tracker = @entry.invoice_request_tracker

      if is_return
        @entry.update(post_date: nil)
      else
        @entry.update(cancelled_date: Date.today, editor: current_user)
      end

      if tracker.present?
        is_return ? tracker.trackable.invoice_issued! : tracker.trackable.invoice_cancelled!

        if tracker.trackable_type == 'LifeInvoiceRequest'
          batches = @entry.entriable_type == 'LoanInsurance::GroupRemit' ? @entry.loan_batches : @entry.batches
          batches.update_all(invoice_id: nil)
        end
      end

      @entry.general_ledgers.update_all(transaction_date: nil)
    end

    if is_return
      redirect_to treasury_cashier_entry_path(@entry), alert: 'Invoice returned' if @entry.pending!
    else
      redirect_to treasury_cashier_entry_path(@entry), alert: 'Invoice cancelled' if @entry.cancelled!
    end
  end

  def download
    @receipt = @entry
    set_printout_variables(@receipt)

    respond_to do |format|
      format.pdf { render pdf: "OR##{@receipt.or_no}", page_size: 'A4' }
    end
  end

  def print
    @receipt = @entry
    set_printout_variables(@receipt)

    respond_to do |format|
      format.pdf { render pdf: "OR##{@receipt.or_no}", page_size: 'A4' }
    end
  end

  def for_approval_index
    @entries = Treasury::CashierEntry.where(status: :for_approval).order(created_at: :desc)
    @pagy, @entries = pagy(@entries, items: 10)
  end

  def get_coop_branch_and_plan
    coop = GlobalID::Locator.locate(params[:gid]) # fetch record

    if coop.instance_of?(Cooperative)
      branches = coop.coop_branches.order(:name)
      plans = coop.agreements.map(&:plan)

      render json: { branches: branches.as_json(only: [:id, :name]), plans: plans.as_json(only: [:id, :name]) }
    else
      render json: { error: 'Invalid cooperative ID' }, status: :not_found
    end
  end

  def commission_breakdown
    @entry = Treasury::CashierEntry.find(params[:id])
    @group_remit = @entry.entriable
    @batches = @group_remit.batches
    @loan_batches = @group_remit.loan_batches.where(invoice_id: @entry.id)

    @grouped_and_summed_batches = @loan_batches
                                .group_by { |batch| batch.rate.agent_sf }  # Group by `agent_sf`
  end

  private
  def entry_params
    params.require(:treasury_cashier_entry).permit(
      :product_category, :overage_premium?, :deposit, :service_fee, :or_no, :or_date, :global_entriable,
      :treasury_account_id, :amount, :agreement_id, :plan_id, :agent_id, :vatable, :unuse, :discount, :withholding_tax,
      :vatable_amount, :vat_exempt, :zero_rated, :vat, :insurance, :discounted, :particulars, :cash, :check,
      :coop_branch_id, :employee_id, :nl_id, :req_id, :address, :agent_com, :policy_number, :fao, :coop_branch_name
    )
  end

  def set_entry
    @entry = Treasury::CashierEntry.find(params[:id])
  end

  def set_entriables
    @entriables = Cooperative.all.order(:name).select(:name, :id) + Payee.without_coop.order(:name).select(:name, :id)
  end

  def set_index_variables
    @status = params[:status]
    @date_from = params[:date_from]
    @date_to = params[:date_to]
    @employee = Employee.find(params[:u]) if params[:u].present?
    @branch = Branch.find(params[:branch_id]) if params[:branch_id].present?
  end

  def index_entries
    current_user.head? ? Treasury::CashierEntry.all : Treasury::CashierEntry.by_branch(current_user.userable.branch)
  end

  def set_printout_variables(receipt)
    entriable = receipt.entriable
    @entry = entriable.instance_of?(Payment) ? entriable.payable.agreement.cooperative : entriable
    @amount_in_words = receipt.amount_to_words
    @payment_type = receipt.particulars
    @vat = receipt.vat
  end

  def set_select_options(entriable)
    @coop_branches = entriable.coop_branches.order(:name)
    @plans = entriable.agreements.map(&:plan)
  end
end
