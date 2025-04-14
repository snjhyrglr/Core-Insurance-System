class Treasury::BusinessChecksController < ApplicationController
  before_action :set_check, only: [:update_status, :print, :edit, :update]

  def index
    # if params[:check_number].present?
    #   @checks = Treasury::BusinessCheck.where(check_number: params[:check_number])
    # else
    #   @checks = Treasury::BusinessCheck.all.order(created_at: :desc)
    # end

    @q = Treasury::BusinessCheck.joins(:voucher)
        .where(voucher: {product_category: params[:category]})
        .ransack(params[:q])

    @checks = @q.result

    if params[:current].present?
      @checks = @checks.where(employee: current_user.userable)
    end

    if params[:status].present?
      @checks = @checks.where(status: params[:status])
    end

    @pagy, @checks = pagy(@checks, items: 10)
  end

  def update_status
    @check.update!(status: params[:status])
    @voucher = @check.voucher
    # total_business_checks = @voucher.business_checks.issued.sum(:amount)
    # @voucher.amount == total_business_checks ? @voucher.update!(claimable: true) : @voucher.update!(claimable: false)

    @voucher.notify_creator("Business check for Check Voucher #{@voucher.voucher} #{params[:status]}.")

    redirect_to accounting_check_path(@voucher), notice: "Check #{params[:status]}"
  end

  def print
    @amount_in_words = amount_to_words(@check.amount)
    @check_date_month = @check.check_date.strftime("%m").split('').join('&nbsp;&nbsp;')
    @check_date_day = @check.check_date.strftime("%d").split('').join('&nbsp;&nbsp;')
    @check_date_year = @check.check_date.strftime("%Y").split('').join('&nbsp;&nbsp;')

    respond_to do |format|
      format.pdf do
        render pdf: "Check##{@check.check_number}",
               page_size: "A4",
               margin: { top: 5, bottom: 10, left: 10, right: 10 }
      end
    end
  end

  def edit
  end

  def update
    if @check.update(check_params.merge(status: :claimed))
      redirect_to accounting_check_path(@check.voucher), notice: "Business check updated"
    else
      render :edit
    end
  end

  def requests
    @vouchers = Accounting::Check.for_business_check.send(params[:category].to_sym).order(created_at: :desc)
    @pagy, @vouchers = pagy(@vouchers, items: 10)
  end

  def search
    search_voucher

    if @voucher
      redirect_to accounting_check_path(@voucher)
    else
     redirect_to treasury_checks_path, alert: "Check voucher not found"
    end
  end

  private

  def check_params
    params.require(:treasury_business_check).permit(:notes)
  end

  def set_check
    @check = Treasury::BusinessCheck.find(params[:id])
  end

  def search_voucher
    @voucher = Accounting::Check.find_by(voucher: params[:voucher], status: :posted)
  end

  def amount_to_words(amount)
    # Convert the integer part to words
    integer_part_words = amount.to_i.to_words

    # Convert the decimal part to words
    decimal_part = (amount.modulo(1) * 100).to_i

    # Format the result
    result = "#{integer_part_words.titleize} Pesos and #{decimal_part}/100 only"
  end
end
