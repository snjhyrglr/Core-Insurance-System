class TransmittalsController < ApplicationController
  before_action :set_transmittal, only: %i[ show edit update destroy remove_or ]

  def reindex
    Transmittal.reindex!

    redirect_to transmittals_path, notice: "Transmittal reindex done."
  end

  # GET /transmittals
  def index
    # Rails.logger.debug "Params: #{params[:q].inspect}"
    @q = Transmittal.ransack(params[:q])
    @transmittals = @q.result.includes(:transmittal_ors).distinct

    if current_user.is_mis?
      if params[:e].present?
        @transmittals = @transmittals.where(transmittal_type: :mis, user: current_user)
      else
        @transmittals = @transmittals.where(transmittal_type: :mis)
      end
    elsif current_user.is_und?
      @transmittals = @transmittals.where(transmittal_type: :und, user: current_user)
    else
      @transmittals = Transmittal.all
    end
    if params[:q].present?
      if current_user.is_mis?
        @transmittals = Transmittal.pagy_search(params[:q], filter: "transmittal_type = 0")
      elsif current_user.is_und?
        @transmittals = Transmittal.pagy_search(params[:q], filter: "transmittal_type = 1")
      else
        @transmittals = Transmittal.all
      end
      if params[:e].present?
        @transmittals = Transmittal.pagy_search(params[:q], filter: "user_id = #{params[:e]}")
      else
        @transmittals = Transmittal.pagy_search(params[:q])
      end
    end
    # Added receipt_number to transmittal_ors to be able to search by OR number using ransack gem
    # if params[:search].present?
    #   if current_user.is_mis?
    #     group_remit = GroupRemit.find_by(official_receipt: params[:search])
    #     payment = Payment.find_by(payable: group_remit)
    #     cashier_entry = Treasury::CashierEntry.find_by(entriable: payment)
    #     @transmittals = @transmittals.includes(:transmittal_ors).where(transmittal_ors: { transmittable: cashier_entry})
    #   else
    #     process_coverage = ProcessCoverage.includes(:group_remit).find_by(group_remit: { official_receipt: params[:search]})
    #     @transmittals = @transmittals.includes(:transmittal_ors).where(transmittal_ors: { transmittable: process_coverage})
    #   end
    # end

    if params[:date_from].present? && params[:date_to].present?
      @transmittals = @transmittals.where(created_at: params[:date_from].to_date.beginning_of_day..params[:date_to].to_date.end_of_day)
    end

    if params[:remittance_code].present?
      remittance_code = "%#{params[:remittance_code].squish}%"

      # Search for GroupRemit first, fall back to LoanInsurance::GroupRemit if none found
      @remittances = { ids: LoanInsurance::GroupRemit.where("name LIKE ?", remittance_code).pluck(:id), type: 'LoanInsurance::GroupRemit' }
      @remittances = { ids: GroupRemit.where("name LIKE ?", remittance_code).pluck(:id), type: 'Remittance' } if @remittances[:ids].empty?

      # Filter transmittals by the found remittances
      @transmittals = @transmittals
        .joins(:transmittal_ors)
        .where(transmittal_ors: { transmittable_id: @remittances[:ids], transmittable_type: @remittances[:type] })
    end

    if params[:q].present?
      @pagy, @transmittals = pagy_meilisearch(@transmittals, limit: 20)
    else
      @pagy, @transmittals = pagy(@transmittals, items: 20)
    end
  end

  # GET /transmittals/1
  def show
    @transmittables = @transmittal.transmittal_ors
  end

  # GET /transmittals/new
  def new
  @type = params[:b_ids].present? ? "mis" : nil
    @group_remits = GroupRemit.where(id: params[:b_ids])
    @group_remit_ids = @group_remits.pluck(:id)

    if Rails.env.development?
      @transmittal = Transmittal.new(description: FFaker::Lorem.phrase)
    else
      @transmittal = Transmittal.new
    end
    # @transmittal.transmittal_ors.build
  end

  # GET /transmittals/1/edit
  def edit
  end

  # POST /transmittals
  def create
    @transmittal = Transmittal.new(transmittal_params)
    @transmittal.transmittal_type = current_user.is_mis? ? "mis" : "und"
    @transmittal.set_code_and_type(current_user)
    @transmittal.user = current_user

    if params[:transmittal][:transmittal_ors_attributes].nil? && params[:transmittal][:group_remit_ids].nil?
      # flash.now[:alert] =
      # redirect_to :new, alert: "Please add ORs/PCs before saving transmittal."
      redirect_back fallback_location: { action: "new" }, alert: "Please add ORs/PCs before saving transmittal."
    else

      if @transmittal.save
          @transmittal.save_items(params[:transmittal][:transmittal_ors_attributes], params[:transmittal][:group_remit_ids])
          redirect_to @transmittal, notice: "Transmittal was successfully created."
      else
        render :new, status: :unprocessable_entity
      end

    end
  end

  # PATCH/PUT /transmittals/1
  def update
    if @transmittal.update(transmittal_params)
      redirect_to @transmittal, notice: "Transmittal was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /transmittals/1
  def destroy
    @transmittal.destroy
    redirect_to transmittals_url, notice: "Transmittal was successfully destroyed.", status: :see_other
  end

  def remove_or
    @transmittal_or = TransmittalOr.find(params[:or]).destroy
    redirect_to @transmittal, notice: "OR removed in the transmittal.", status: :see_other
  end

  def report
    @group_remits = GroupRemit.left_joins(cashier_entries: :payment_receipts).where(mis_user: current_user).order(created_at: :desc)

    respond_to do |format|
      format.html
      format.xlsx {
        response.headers['Content-Disposition'] = 'attachment; filename="transmittals_report_' + Date.current.strftime('%Y%m%d') + '.xlsx"'
      }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_transmittal
      @transmittal = Transmittal.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def transmittal_params
      params.require(:transmittal).permit(:description, :transmittal_type, :group_remit_ids,
        transmittal_ors_attributes: [:global_transmittable, :_destroy]
      )
    end


end
