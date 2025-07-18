class Treasury::ReportsController < ApplicationController

  def index
  end

  def production_report
    @receipts = PaymentReceipt.includes(:invoices).posted.where(receipt_date: params[:date_from]..params[:date_to])
    @receipts = @receipts.where(branch: current_user.userable.branch) unless current_user.head?

    if params[:product_category].present? && params[:product_category] != 'all'
      @receipts = @receipts.where(product_category: params[:product_category])

      # if params[:product_category] == 'life'
      #   @receipts = @receipts.joins(invoices: :plan).distinct
      # end
    end

    respond_to do |format|
      format.xlsx {
        category = params[:product_category].presence || 'all'
        date_from = params[:date_from].presence || @receipts.minimum(:receipt_date)
        date_to = params[:date_to].presence || @receipts.maximum(:receipt_date)
        date_from_str = date_from.present? ? Date.parse(date_from.to_s).strftime('%Y%m%d') : 'start'
        date_to_str = date_to.present? ? Date.parse(date_to.to_s).strftime('%Y%m%d') : 'end'
        filename = "#{category}_production_report_#{date_from_str}_to_#{date_to_str}.xlsx"
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def deposits_summary
    # Get date range with defaults
    date_from = params[:date_from] || Date.today.beginning_of_year
    date_to = params[:date_to] || Date.today

    # Get all bank accounts with their deposits in the date range
    @bank_accounts = Treasury::Account.bank_accounts.includes(:payment_receipts)

    # Calculate deposits for each bank account
    @deposits_data = @bank_accounts.map do |bank|
      deposits_amount = bank.deposits(date_from, date_to)

      # Apply branch filter if user is not head
      if !current_user.head?
        deposits_amount = bank.posted_receipts(date_from, date_to)
                             .where(branch: current_user.userable.branch)
                             .sum(:amount)
      end

      # Ensure amount is a decimal/number
      amount = deposits_amount.to_d

      {
        bank: bank,
        amount: amount
      }
    end

    # Filter out banks with zero deposits (convert to decimal for comparison)
    @deposits_data = @deposits_data.select { |data| data[:amount] > 0.to_d }

    # Calculate total
    @total_deposits = @deposits_data.sum { |data| data[:amount] }

    # Store date range for the view
    @date_from = date_from
    @date_to = date_to

    respond_to do |format|
      format.xlsx {
        filename = 'BANK_DEPOSITS_SUMMARY.xlsx'
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def bank_deposit
    @bank = Treasury::Account.bank_accounts.find(params[:id])
    # @invoices = Treasury::CashierEntry
    #             .joins(:payment_receipts)
    #             .where(payment_receipts: {
    #               accountable: @bank,
    #               deposit_date: params[:date_from]..params[:date_to]
    #             })
    @payment_receipts = PaymentReceipt.posted
                          .where(accountable: @bank, deposit_date: params[:date_from]..params[:date_to])

    @payment_receipts = @payment_receipts.where(branch: current_user.userable.branch) unless current_user.head?

    # @pagy, @invoices = pagy(@invoices, items: 50)

    respond_to do |format|
      format.xlsx {
        filename = 'BANK_DEPOSIT_REPORT.xlsx'
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def collection_index
    # @invoices = Treasury::CashierEntry
    #             .with_payment_receipts(params[:date_from], params[:date_to])

    # @invoices = @invoices.where(branch: current_user.userable.branch) unless current_user.head?

    @receipts = PaymentReceipt.posted.left_joins(:invoices)
                              .where(receipt_date: params[:date_from]..params[:date_to])
                              .distinct

    @receipts = @receipts.where(branch: current_user.userable.branch) unless current_user.head?

    # Filter by product category if specified
    if params[:product_category].present?
      @receipts = @receipts.where(product_category: params[:product_category])
    end

    @with_ledger_entries = params[:with_ledger_entries] == '1'

    # @agents = Agent.joins(:cashier_entries).distinct.order(:last_name).map {|a| [a.to_s, a.id]}
    # @plans = Plan.where.not(plan_type: :gyrt).map {|p| [p.name, p.id]} << ['GROUP YEARLY RENEWABLE TERM', 'gyrt']


    respond_to do |format|
      format.xlsx {
        filename = 'COLLECTION_REPORT.xlsx'
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def collection_per_agent
    @invoices = Treasury::CashierEntry
                .with_payment_receipts(params[:date_from], params[:date_to])
                .by_agent(params[:agent_id])

    respond_to do |format|
      format.xlsx {
        filename = 'COLLECTION_PER_AGENT_REPORT.xlsx'
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def collection_per_plan
    @plan = Plan.find(params[:plan_id])
    @invoices = Treasury::CashierEntry
                .with_payment_receipts(params[:date_from], params[:date_to])
                .where(plan: @plan)

    # Filter by branch if user is not head
    @invoices = @invoices.where(branch: current_user.userable.branch) unless current_user.head?

    respond_to do |format|
      format.xlsx {
        filename = 'COLLECTION_PER_PLAN_REPORT.xlsx'
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def receivables
    @invoices = Treasury::CashierEntry
                .posted
                .within_or_date(params[:date_from], params[:date_to])
                .order(or_date: :desc)

    @invoices = @invoices.where(branch: current_user.userable.branch) unless current_user.head?

    # Filter by product category if specified
    if params[:product_category].present?
      @invoices = @invoices.where(product_category: params[:product_category])
    end

    @with_ledger_entries = params[:with_ledger_entries] == '1'

    respond_to do |format|
      format.xlsx {
        filename = 'RECEIVABLES_REPORT.xlsx'
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def aged_receivables
    # Define date ranges
    today = Date.today
    range_0_30 = 30.days.ago..today
    range_30_60 = 60.days.ago..30.days.ago
    range_60_90 = 90.days.ago..60.days.ago
    range_91_plus = ..90.days.ago

    @invoices = Treasury::CashierEntry.posted

    buckets = [
      { label: '0-30 Days', range: range_0_30 },
      { label: '30-60 Days', range: range_30_60 },
      { label: '60-90 Days', range: range_60_90 },
      { label: '91+ Days', range: range_91_plus }
    ]

    @aging_data = buckets.map do |bucket|
      bucket_invoices = @invoices.where(or_date: bucket[:range])
      due = bucket_invoices.sum(:deposit)
      collected = bucket_invoices.joins(:payment_receipts).merge(PaymentReceipt.posted).sum('payment_receipts.amount')
      percent = due > 0 ? (collected.to_f / due * 100) : 0
      {
        period: bucket[:label],
        amount_due: due,
        amount_collected: collected,
        percentage: percent.round(2)
      }
    end

    @total_due = @aging_data.sum { |row| row[:amount_due] }
    @total_collected = @aging_data.sum { |row| row[:amount_collected] }

    respond_to do |format|
      format.xlsx {
        filename = 'AGED_RECEIVABLES_REPORT.xlsx'
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def cancelled_checks
    @cancelled_checks = Treasury::BusinessCheck.cancelled.where(check_date: params[:date_from]..params[:date_to])
    @cancelled_checks = @cancelled_checks.joins(:voucher).where(voucher: { branch: current_user.userable.branch } ) unless current_user.head?

    respond_to do |format|
      format.xlsx {
        filename = 'CANCELLED_CHECKS_REPORT.xlsx'
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def cancelled_receipts
    @cancelled_receipts = PaymentReceipt.cancelled
                        .where(receipt_date: params[:date_from]..params[:date_to])

    @cancelled_receipts = @cancelled_receipts.where(branch: current_user.userable.branch) unless current_user.head?

    respond_to do |format|
      format.xlsx {
        filename = 'CANCELLED_RECEIPTS_REPORT.xlsx'
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end

  def cancelled_invoices
    @cancelled_invoices = Treasury::CashierEntry.cancelled
                        .where(or_date: params[:date_from]..params[:date_to])

    @cancelled_invoices = @cancelled_invoices.where(branch: current_user.userable.branch) unless current_user.head?

    respond_to do |format|
      format.xlsx {
        filename = 'CANCELLED_INVOICES_REPORT.xlsx'
        response.headers['Content-Disposition'] = "attachment; filename=\"#{filename}\""
      }
    end
  end


end
