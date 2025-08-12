class Treasury::CashierEntriesController < ApplicationController
  before_action :set_entry, only: %i[ show edit update cancel return_to_pending download print commission_breakdown]
  before_action :set_entriables, only: %i[ new create edit update]

  def index
    set_index_variables
    build_search_results

    respond_to do |format|
      format.html
      format.xlsx {
        response.headers['Content-Disposition'] = 'attachment; filename="treasury_invoices_' + Date.current.strftime('%Y%m%d') + '.xlsx"'
      }
    end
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
      for_invoice_batches = @group_remit.batches.where.missing(:invoice).approved
      remit_presenter = LoanInsuranceBatchPresenter.new(for_invoice_batches)
      @amount               = remit_presenter.total_gross_premium.gsub(',','').to_d.round(2)
      @service_fee          = remit_presenter.total_coop_service_fee.gsub(',','').to_d.round(2)
      @other_fees           = remit_presenter.total_unused_premium.gsub(',','').to_d.round(2)
      @deposit              = remit_presenter.total_net_premium.gsub(',','').to_d.round(2)
      @ref_receipts         = @group_remit.reference_receipts
      @ref_numbers          = @ref_receipts.map(&:ref_no).join(', ')
      @ref_date             = @ref_receipts&.first&.ref_date
    end

    @entry = Treasury::CashierEntry.new(
      or_no:        Treasury::CashierEntry.last_or_series(current_user.userable.branch),
      or_date:      Date.today,
      particulars:  @group_remit.present? ? @group_remit.agreement.plan.name : nil
    )

    # @entry.build_reference_receipt
    # group_remit_id = params[:gr_id]

    if params[:nl_id].present?
      @nl_request     = Nonlife::InvoiceRequest.find(params[:nl_id])
      @entry.vatable  = true if @nl_request.vat > 0
      @amount         = @nl_request&.amount
      @deposit        = @nl_request&.amount
    end

    set_select_options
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
      for_invoice_batches = @group_remit.batches.where.missing(:invoice).approved
      remit_presenter = LoanInsuranceBatchPresenter.new(for_invoice_batches)
      @amount               = remit_presenter.total_gross_premium.gsub(',','').to_d.round(2)
      @service_fee          = remit_presenter.total_coop_service_fee.gsub(',','').to_d.round(2)
      @other_fees           = remit_presenter.total_unused_premium.gsub(',','').to_d.round(2)
      @deposit              = remit_presenter.total_net_premium.gsub(',','').to_d.round(2)
      # @amount               = @group_remit.get_approved_premiums_without_ors
      # @service_fee          = @group_remit.coop_commission_without_ors
      # @other_fees           = @group_remit.try(:unused_premium_without_ors) || 0
      # @deposit              = @group_remit.invoice_form_net_premium
      @ref_receipts         = @group_remit.reference_receipts
    end

    ActiveRecord::Base.transaction do
      if @entry.save
        req = @nl_request || @life_invoice_request

        if req.present?
          req.invoice_issued!
          InvoiceRequestTracker.create!(trackable: req, invoice: @entry)
        end

        if entry_params[:ref_no].present? && entry_params[:ref_date].present?
          reference_receipt = ReferenceReceipt.find_or_initialize_by(ref_no: entry_params[:ref_no])
          reference_receipt.ref_date = entry_params[:ref_date]
          reference_receipt.created_by = current_user
          reference_receipt.ar_type = 'Payment'
          reference_receipt.save!

          @entry.reference_receipt_group_remits.create!(
            referencable: @entry,
            reference_receipt: reference_receipt,
            agreement_id: @group_remit&.agreement_id ,
            plan: @group_remit&.name,
            amount: @entry.amount
          )
        end

        redirect_to @entry, notice: 'Invoice created!'
      else
        # set_select_options(@entry.entriable) if @entry.entriable_type == 'Cooperative'
        set_select_options(@entry.entriable)
        render :new, status: :unprocessable_entity
      end
    end
  end

  def edit
    @group_remit          = @entry.entriable if ['LoanInsurance::GroupRemit', 'GroupRemit', 'Remittance'].include?(@entry.entriable_type)
    @life_invoice_request = @entry.invoice_request_tracker&.trackable
    # @entry.build_reference_receipt unless @entry.reference_receipt
    @ref_receipts         = @entry.reference_receipts
    @ref_numbers          = @ref_receipts.map(&:ref_no).join(', ')
    @ref_date             = @ref_receipts&.first&.ref_date

    set_select_options

    if @entry.for_nonlife?
      @nl_request = @entry.entriable
    end
  end

  def update
    @group_remit = @entry.entriable if ['LoanInsurance::GroupRemit', 'GroupRemit', 'Remittance'].include?(@entry.entriable_type)
    @life_invoice_request = @entry.invoice_request_tracker&.trackable
    @ref_receipts         = @entry.reference_receipts
    @ref_numbers          = @ref_receipts.map(&:ref_no).join(', ')
    @ref_date             = @ref_receipts&.first&.ref_date

    if @entry.update(entry_params)
      @entry.set_net_amount

      redirect_to @entry, notice: 'Entry updated'
    else
      set_select_options(@entry.entriable)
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

  def build_search_results
    # Debug: Log the exact parameters being used
    Rails.logger.info '=== Treasury Index Debug ==='
    Rails.logger.info "Params: #{params.inspect}"
    Rails.logger.info "Current user head?: #{current_user.head?}"
    Rails.logger.info "Employee from params: #{@employee.inspect}"
    Rails.logger.info "without_pr param: #{params[:without_pr]}"
    Rails.logger.info "Using Meilisearch approach: #{params[:without_pr] == 'true' ? 'search_without_payment_receipts' : 'standard_search'}"

    if params[:without_pr] == 'true'
      handle_without_receipts_search
    else
      handle_standard_search
    end
  end

  def handle_without_receipts_search
    # Use the new Meilisearch method that includes the without receipts logic
    begin
      meilisearch_results = Treasury::CashierEntry.search_without_payment_receipts(search_term, search_options)
      if meilisearch_results.nil?
        # Fallback to empty result set if search fails
        @pagy, @entries = pagy(Treasury::CashierEntry.none, items: 20)
      else
        @pagy, @entries = pagy_meilisearch(meilisearch_results, items: 20)
      end
    rescue StandardError => e
      Rails.logger.error "Meilisearch error in handle_without_receipts_search: #{e.message}"
      @pagy, @entries = pagy(Treasury::CashierEntry.none, items: 20)
    end
  end

  def handle_standard_search
    if request.format.xlsx?
      @entries = Treasury::CashierEntry.search(search_term, search_options)
    else
      begin
        meilisearch_results = Treasury::CashierEntry.pagy_search(search_term, search_options)
        if meilisearch_results.nil?
          # Fallback to empty result set if search fails
          @pagy, @entries = pagy(Treasury::CashierEntry.none, items: 20)
        else
          @pagy, @entries = pagy_meilisearch(meilisearch_results, items: 20)
        end
      rescue StandardError => e
        Rails.logger.error "Meilisearch error in handle_standard_search: #{e.message}"
        @pagy, @entries = pagy(Treasury::CashierEntry.none, items: 20)
      end
    end
  end

  # def perform_meilisearch
  #   # This method is no longer needed since we're using the class methods
  #   if filter_string.present?
  #     Treasury::CashierEntry.search(search_term, filter: filter_string, sort: ['or_date:desc'])
  #   else
  #     Treasury::CashierEntry.search(search_term, sort: ['or_date:desc'])
  #   end
  # end

  # def extract_ids_from_search_results(search_results)
  #   # This method is no longer needed since we're not doing hybrid approach
  #   return [] unless search_results.present?

  #   if search_results.respond_to?(:hits)
  #     search_results.hits.map { |hit| hit['id'] }
  #   elsif search_results.is_a?(Array)
  #     search_results.map(&:id)
  #   else
  #     []
  #   end
  # end

  def search_term
    @search_term ||= params[:search].present? ? params[:search] : '*'
  end

  def search_options
    options = {
      sort: ['or_date:desc'],
      limit: 100000  # Set high limit to get many more records
    }
    options[:filter] = filter_string if filter_string.present?
    options
  end

  def filter_string
    @filter_string ||= build_filters.join(' AND ')
  end

  def build_filters
    filters = []
    filters.concat(date_filters)
    filters.concat(category_filters)
    filters.concat(user_filters)
    filters.concat(status_filters)
    filters.compact.reject(&:blank?)
  end

  def date_filters
    filters = []
    date_from = parse_date(params[:date_from])
    date_to = parse_date(params[:date_to])

    filters << "or_date >= #{date_from.iso8601.inspect}" if date_from
    filters << "or_date <= #{date_to.iso8601.inspect}" if date_to
    filters
  end

  def category_filters
    filters = []

    # Handle product category filtering
    if params[:product_category].present? && params[:product_category] != 'All'
      filters << "product_category = #{params[:product_category].to_i}"
    end

    filters
  end

  def user_filters
    filters = []

    # Apply employee filter when present in params
    if params[:u].present?
      filters << "employee_id = #{params[:u].to_i}"
    end

    # Apply branch filter for non-head users
    filters << "branch_id = #{current_user.userable.branch.id}" if current_user.present? && !current_user.head?
    filters
  end

  def status_filters
    filters = []

    # Only add status filter if not using without_pr (which handles its own status filtering)
    if params[:without_pr] != 'true' && @status.present?
      status_enum_value = Treasury::CashierEntry.statuses[@status.to_s]
      filters << "status = #{status_enum_value}" if status_enum_value.present?
    end

    filters
  end

  def parse_date(date_param)
    Date.parse(date_param) rescue nil
  end

  def log_search_filters
    Rails.logger.info "Meilisearch filters: #{filter_string}" if filter_string.present?
  end

  def entry_params
    params.require(:treasury_cashier_entry).permit(
      :product_category, :overage_premium?, :deposit, :service_fee, :or_no, :or_date, :global_entriable,
      :treasury_account_id, :amount, :agreement_id, :plan_id, :agent_id, :vatable, :unuse, :discount, :withholding_tax,
      :vatable_amount, :vat_exempt, :zero_rated, :vat, :insurance, :discounted, :particulars, :cash, :check,
      :coop_branch_id, :employee_id, :nl_id, :req_id, :address, :agent_com, :policy_number, :fao, :coop_branch_name,
      :reference_receipt_id, :ref_no, :ref_date,
      reference_receipt_attributes: [:ref_no, :ref_date]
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
    @branch = if params[:branch_id].present?
                Branch.find(params[:branch_id])
              else
                current_user.userable.branch unless current_user.head?
              end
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

  def set_select_options(entriable = nil)
    @coop_branches = entriable&.coop_branches&.order(:name)
    @plans = if params[:nl_id].present? || params[:nl].present? || @entry.nonlife?
               Plan.non_life.order(name: :asc)
             else
               entriable&.agreements&.map(&:plan)
             end
  end
end
