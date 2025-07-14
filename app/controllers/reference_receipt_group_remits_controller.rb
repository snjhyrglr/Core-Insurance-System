class ReferenceReceiptGroupRemitsController < ApplicationController
    before_action :set_rrgr, only: [:update]
  
    def update

       


      if @rrgr.update(rrgr_params)
        redirect_to request.referer, notice: "Deposited amount updated successfully."
      else
        redirect_to request.referer, alert: @rrgr.errors.full_messages.to_sentence
      end
    end
  
    private
  
    def set_rrgr
      @rrgr = ReferenceReceiptGroupRemit.find(params[:id])
    end
  
    def rrgr_params
      params.require(:reference_receipt_group_remit).permit(:amount)
    end
  end
  