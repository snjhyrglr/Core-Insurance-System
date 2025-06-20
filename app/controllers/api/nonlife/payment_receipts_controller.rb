class Api::Nonlife::PaymentReceiptsController < ApplicationController
  include Api::Nonlife::Authorizable

  before_action :set_payment_receipts, only: [:index]

  def index
    if params[:search].present? || has_filters?
      build_search_results
    end

    render json: {
      data: @payment_receipts.map { |receipt| PaymentReceiptSerializer.new(receipt).as_json }
    }, status: :ok
  rescue StandardError => e
    render json: { error: e.message }, status: :internal_server_error
  end

  private

  def set_payment_receipts
    @payment_receipts = PaymentReceipt.nonlife.includes(:branch, :creator)
  end

  def build_search_results
    begin
      search_results = PaymentReceipt.search(search_term, search_options)
      if search_results.present?
        # Extract the actual records from Meilisearch results
        payment_receipt_ids = search_results.hits.map { |hit| hit['id'] }
        @payment_receipts = PaymentReceipt.nonlife
                                         .includes(:branch, :creator)
                                         .where(id: payment_receipt_ids)
      else
        @payment_receipts = PaymentReceipt.none
      end
    rescue StandardError => e
      Rails.logger.error "Meilisearch error in PaymentReceiptsController: #{e.message}"
      @payment_receipts = PaymentReceipt.none
    end
  end

  def search_term
    @search_term ||= params[:search].present? ? params[:search] : '*'
  end

  def search_options
    options = { sort: ['receipt_date:desc'] }
    options[:filter] = filter_string if filter_string.present?
    options[:limit] = params[:limit].present? ? params[:limit].to_i : 100
    options
  end

  def filter_string
    @filter_string ||= build_filters.join(' AND ')
  end

  def build_filters
    filters = []
    filters.concat(date_filters)
    filters.concat(status_filters)
    filters.concat(branch_filters)
    filters.concat(category_filters)
    filters.compact.reject(&:blank?)
  end

  def date_filters
    filters = []
    date_from = parse_date(params[:date_from])
    date_to = parse_date(params[:date_to])

    filters << "receipt_date >= #{date_from.iso8601.inspect}" if date_from
    filters << "receipt_date <= #{date_to.iso8601.inspect}" if date_to

    filters
  end

  def status_filters
    filters = []

    if params[:status].present? && params[:status] != 'all'
      status_enum_value = PaymentReceipt.statuses[params[:status].to_s]
      filters << "status_value = #{status_enum_value}" if status_enum_value.present?
    end

    filters
  end

  def branch_filters
    filters = []

    if params[:branch_id].present?
      filters << "branch_id = #{params[:branch_id].to_i}"
    end

    filters
  end

  def category_filters
    filters = []
    # Force nonlife category filter
    filters << "product_category_value = #{PaymentReceipt.product_categories[:nonlife]}"

    filters
  end

  def parse_date(date_param)
    Date.parse(date_param) rescue nil
  end

  def has_filters?
    params[:date_from].present? || params[:date_to].present? ||
    params[:status].present? || params[:branch_id].present? ||
    params[:vatable].present?
  end
end
