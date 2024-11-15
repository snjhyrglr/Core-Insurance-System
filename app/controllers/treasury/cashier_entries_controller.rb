class Treasury::CashierEntriesController < ApplicationController
  before_action :set_entry, only: %i[ show edit update cancel ]
  before_action :set_entriables, only: %i[ new create edit update]

  def download
    @receipt = Treasury::CashierEntry.find(params[:id])
    @entry = @receipt.entriable.instance_of?(Payment) ? @receipt.entriable.payable.agreement.cooperative : @receipt.entriable
    @amount_in_words = amount_to_words(@receipt.amount)
    @payment_type = @receipt.particulars
    @vat = @receipt.vat

    respond_to do |format|
      format.pdf do
        render pdf: "OR##{@receipt.or_no}",
               page_size: "A4"
      end
    end
  end

  def print
    @receipt = Treasury::CashierEntry.find(params[:id])
    @entry = @receipt.entriable.instance_of?(Payment) ? @receipt.entriable.payable.agreement.cooperative : @receipt.entriable
    @amount_in_words = amount_to_words(@receipt.amount)
    @payment_type = @receipt.particulars
    @vat = @receipt.vat
    # @positions = analyze_pdf("app/assets/pdfs/or_format.pdf", @receipt)

    respond_to do |format|
      format.pdf do
        render pdf: "OR##{@receipt.or_no}",
               page_size: "A4"
      end
    end
  end

  def index
    @entry = Treasury::CashierEntry.new
    entries = current_user.head? ? Treasury::CashierEntry.all : Treasury::CashierEntry.where(branch: current_user.userable.branch)
    @q = entries.ransack(params[:q])
    @entries = @q.result.order(created_at: :desc)
    @entries = @entries.where(status: params[:status]) unless params[:status].nil?
    @entries = @entries.where(employee: params[:u]) unless params[:u].nil?

    if params[:date_from].present? && params[:date_to].present?
      @entries = @entries.where(created_at: params[:date_from].to_date.beginning_of_day..params[:date_to].to_date.end_of_day)
    end

    @pagy, @entries = pagy(@entries, items: 20)
  end

  def for_approval_index
    @entries = Treasury::CashierEntry.where(status: :for_approval).order(created_at: :desc)

    @pagy, @entries = pagy(@entries, items: 10)
  end

  def show
    @coop = @entry.entriable
    @ledgers = @entry.general_ledgers
    @bills = @entry.bills
  end

  def new
    last_series = or_series
    @entry = Treasury::CashierEntry.new(or_no: or_series, or_date: Date.today)

    if params[:gr_id].present?
      @group_remit = GroupRemit.find(params[:gr_id])
      @entry.amount = @group_remit.compute_net_premium
      @entry.payment = Treasury::CashierEntry.payments[@group_remit.agreement.plan.acronym.downcase]
    end
  end

  def edit
    if @entry.entriable_type == 'Cooperative'
      @coop_branches = @entry.entriable.coop_branches.order(:name)
      @plans = @entry.entriable.agreements.map(&:plan)
    end
  end

  def create
    @entry = Treasury::CashierEntry.new(entry_params.merge(employee: current_user.userable))
    @entry.branch = current_user.userable.branch
    @entry.set_net_amount

    if @entry.entriable_type == "Remittance"
      @group_remit = @entry.entriable
    end

    if @entry.save
      @entry.check_agreement

      redirect_to @entry, notice: "Entry added"
    else
      if @entry.entriable_type == 'Cooperative'
        @coop_branches = @entry.entriable.coop_branches.order(:name)
        @plans = @entry.entriable.agreements.map(&:plan)
      end

      render :new, status: :unprocessable_entity
    end

  end

  def update
    if @entry.update(entry_params)
      @entry.set_net_amount
      @entry.check_agreement

      redirect_to @entry, notice: "Entry updated"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def cancel
    if @entry.cancelled!
      redirect_to treasury_cashier_entry_path(@entry), notice: "OR cancelled"
    end
  end

  def get_coop_branch_and_plan
    coop = GlobalID::Locator.locate(params[:gid])

    # Check if the cooperative is valid
    if coop.instance_of?(Cooperative)
      # Fetch the branches for the cooperative
      branches = coop.coop_branches.order(:name)
      plans = coop.agreements.map(&:plan)

      # Return the branches as JSON
      render json: {
        branches: branches.as_json(only: [:id, :name]),
        plans: plans.as_json(only: [:id, :name])
      }
    else
      # If the cooperative isn't valid, return an error
      render json: { error: "Invalid cooperative ID" }, status: :not_found
    end
  end

  private
  # Use callbacks to share common setup or constraints between actions.
  def set_entry
    @entry = Treasury::CashierEntry.find(params[:id])
  end

  def set_entriables
    @entriables = Cooperative.all.order(:name).select(:name, :id) + Payee.without_coop.order(:name).select(:name, :id)
  end

  # Only allow a list of trusted parameters through.
  def entry_params
    params.require(:treasury_cashier_entry).permit(:deposit, :service_fee, :or_no, :or_date, :global_entriable, :treasury_account_id, :amount, :agreement_id, :plan_id, :agent_id, :vatable, :unuse, :discount, :withholding_tax, :vatable_amount, :vat_exempt, :zero_rated, :vat, :insurance, :discounted, :particulars, :cash, :check, :coop_branch_id)
  end

  def amount_to_words(amount)
    # Convert the integer part to words
    integer_part_words = amount.to_i.to_words

    # Convert the decimal part to words
    decimal_part = (amount.modulo(1) * 100).to_i

    # Format the result
    result = "#{integer_part_words.titleize} Pesos and #{decimal_part}/100 only"
  end

  def payment_type(type)
    case type
    when "lppi"
      "LOAN PAYMENT PROTECTION INSURANCE (LPPI)"
    when "gyrt"
      "GROUP YEARLY RENEWABLE TERM (GYRT)"
    else
      type.titleize
    end
  end

  def or_series
    if Treasury::CashierEntry.where(branch: current_user.userable.branch).present?
      Treasury::CashierEntry.where(branch: current_user.userable.branch).last.or_no.to_i + 1
    else
      1
    end
  end

  # def analyze_pdf(pdf_path, receipt)
  #   # entry = receipt.entriable.instance_of?(Payment) ? receipt.entriable.payable.agreement.cooperative : receipt.entriable
  #   # amount_in_words = amount_to_words(receipt.amount)
  #   # payment_type = payment_type(receipt.payment_type)
  #   # vat = receipt.vat

  #   # pdf = PDF::Reader.new(pdf_path)
  #   # text = pdf.pages.first.text

  #   # replacements = {
  #   #   "March 01, 2024" => "#{receipt.or_date.strftime('%B %d, %Y')}",
  #   #   "CANLA-ON LOCAL GOVERNMENT UNIT" => "#{entry.name}",
  #   #   "CANLA-ON CITY, NEGROS OCCIDENTAL" => "#{entry.get_address}",
  #   #   "299,250.00" => "energetic"
  #   # }


  #   # PDF::Reader.open(pdf_path) do |reader|
  #   #   reader.pages.each do |page|
  #   #     page.text.each_line do |line|
  #   #       # Extract text, x-position, and y-position from each line
  #   #       text = line[:string]
  #   #       x_position = line[:x]
  #   #       y_position = line[:y]

  #   #       # Store text, x-position, and y-position in a hash
  #   #       positions << { text: text, x_position: x_position, y_position: y_position }
  #   #     end
  #   #   end
  #   # end


  #   positions
  # end
end
