
class Api::Nonlife::InvoiceRequestsController < ApplicationController
  include Api::Nonlife::Authorizable

  def create
    @request = Nonlife::InvoiceRequest.new(request_params)
    @request.dst = request_params[:other_charges][:dst].to_f.presence
    @request.lgt = request_params[:other_charges][:lgt].to_f.presence
    @request.pt = request_params[:other_charges][:pt].to_f.presence
    @request.ra = request_params[:other_charges][:ra].to_f.presence
    @request.coc_vf = request_params[:other_charges][:coc_vf].to_f.presence
    @request.coc_sys = request_params[:other_charges][:coc_sys].to_f.presence
    @request.coc_oth = request_params[:other_charges][:coc_oth].to_f.presence
    @request.coc_bc = request_params[:other_charges][:coc_bc].to_f.presence
    @request.nf = request_params[:other_charges][:nf].to_f.presence
    @request.sf = request_params[:other_charges][:sf].to_f.presence
    @request.fst = request_params[:other_charges][:fst].to_f.presence
    @request.oth = request_params[:other_charges][:oth].to_f.presence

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
      :coop_branch,
      :fao,
      :net_amount,
      :vat,
      :agent,
      :plan,
      :branch_code,
      :requestor_name,
      :policy_number,
      :other_charges => [
        :dst,
        :lgt,
        :pt,
        :ra,
        :coc_vf,
        :coc_sys,
        :coc_oth,
        :coc_bc,
        :nf,
        :sf,
        :fst,
        :oth
      ]
    )
  end
end
