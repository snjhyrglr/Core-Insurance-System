
class Api::Nonlife::InvoiceRequestsController < ApplicationController
  include Api::Nonlife::Authorizable

  def create
    @request = Nonlife::InvoiceRequest.new(request_params)

    if @request.save
      render json: { message: "Request created!" }, status: :created
    else
      render json: { message: "Request failed!", errors: @request.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def index
    @requests = Nonlife::InvoiceRequest.all

    render json: { data: @requests }, status: :ok
  end

  private

  def request_params
    params.require(:nonlife_invoice_request).permit(
      :policy_id,
      :policyholder_name,
      :policyholder_address,
      :amount,
      :net_amount,
      :vat,
      :agent,
      :plan,
      :branch_code,
      :requestor_name,
      :policy_number
    )
  end
end
