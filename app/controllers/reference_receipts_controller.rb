class ReferenceReceiptsController < ApplicationController
  before_action :set_reference_receipt, only: %i[ show edit update destroy ]

  # GET /reference_receipts
def index
  if params[:q].present?
    ref_no = params[:q].to_s.gsub("'", "") # prevent injection
    @reference_receipts = ReferenceReceipt.search("", filter: "ref_no = '#{ref_no}'")
  else
    @reference_receipts = ReferenceReceipt.all
  end
end




  # GET /reference_receipts/1
  def show
    @group_remits = ReferenceReceiptGroupRemit.where(reference_receipt_id: @reference_receipt.id)
  end

  # GET /reference_receipts/new
  def new
    @reference_receipt = ReferenceReceipt.new
  end

  # GET /reference_receipts/1/edit
  def edit
  end

  # POST /reference_receipts
  def create
    @reference_receipt = ReferenceReceipt.find_or_initialize_by(ref_no: reference_receipt_params[:ref_no])
    @reference_receipt.assign_attributes(reference_receipt_params)

    group_remit = GroupRemit.find(params[:group_remit_id])

    if ReferenceReceiptGroupRemit.exists?(group_remit_id: group_remit.id)
      redirect_to reference_receipts_path,
                  alert: "This group remit is already linked to an acknowledgment receipt.",
                  status: :unprocessable_entity
      return
    end

    if @reference_receipt.save
      rrgr = ReferenceReceiptGroupRemit.new(
        reference_receipt: @reference_receipt,
        group_remit: group_remit,
        agreement_id: group_remit.agreement_id,
        referencable: group_remit,
        plan: group_remit.name,
        amount: params[:rrgr_amount]
      )

      if rrgr.save
        redirect_to loan_insurance_group_remit_path(group_remit), notice: "Acknowledgment Receipt created successfully."
      else
        redirect_to loan_insurance_group_remit_path(group_remit), alert: rrgr.errors.full_messages.to_sentence, status: :unprocessable_entity
      end
    else
      render :new, status: :unprocessable_entity
      # render_form_with_error(@reference_receipt.errors.full_messages.to_sentence)
    end
  end


  # PATCH/PUT /reference_receipts/1
  def update
    if @reference_receipt.update(reference_receipt_params)
      redirect_to @reference_receipt, notice: "Reference receipt was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /reference_receipts/1
  def destroy
    @reference_receipt.destroy
    redirect_to reference_receipts_url, notice: "Reference receipt was successfully destroyed.", status: :see_other
  end

  private

    def set_reference_receipt
      @reference_receipt = ReferenceReceipt.find(params[:id])
    end

    def reference_receipt_params
      params.require(:reference_receipt).permit(:ref_no, :ref_date, :ar_type, :created_by_id)
    end


    def render_form_with_error(message)
      respond_to do |format|
        format.turbo_stream do
          render partial: "reference_receipts/modal_form", locals: {
            reference_receipt: @reference_receipt,
            group_remit: GroupRemit.find_by(id: params[:group_remit_id]),
            error: message
          }
        end
        format.html { render :new, alert: message }
      end
    end
end
