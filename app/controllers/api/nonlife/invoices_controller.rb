class Api::Nonlife::InvoicesController < ApplicationController
  include Api::Nonlife::Authorizable

  before_action :set_invoices, only: [:index]

  def index
    render json: { data: @invoices.map { |invoice| InvoiceSerializer.new(invoice).as_json } }, status: :ok
  rescue StandardError => e
    render json: { error: e.message }, status: :internal_server_error
  end

  private

  def set_invoices
    @invoices = Treasury::CashierEntry
                .where(entriable_type: "Nonlife::InvoiceRequest")
                .nonlife
                .includes(:branch, :employee)
  end
end
