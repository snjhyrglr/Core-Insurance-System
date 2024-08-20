class Mis::DashboardController < ApplicationController
  def index
    @encoded = GroupRemit.where(mis_entry: true)
    @not_encoded = Treasury::CashierEntry.posted.includes(:agreement).where.not(or_no: GroupRemit.pluck(:official_receipt))
    @transmitted = TransmittalOr.joins(:transmittal).where(transmittal: { transmittal_type: :mis })
    @with_ors = GroupRemit.where.not(id: TransmittalOr.with_ors_already).where(mis_entry: true)
    @lppi_encoded = LoanInsurance::Batch.get_lppi_batches_count(current_user.id)
    @gyrt_encoded = Batch.get_gyrt_encoded(current_user.id)
  end

  def view_ors
    @type = params[:t]
    @ors = case @type
            when 'enc'
              GroupRemit.where(mis_entry: true).order(created_at: :desc)
            when 'nt'
              GroupRemit.where.not(id: TransmittalOr.with_ors_already).where(mis_entry: true).where(mis_user: params[:e].present? ? current_user.id : nil)
            when 'ne'
              if params[:e].present?
                Treasury::CashierEntry.posted.includes(:agreement).where.not(or_no: GroupRemit.pluck(:official_receipt)).where(employee: current_user.userable)
              else
                Treasury::CashierEntry.posted.includes(:agreement).where.not(or_no: GroupRemit.pluck(:official_receipt))
              end
           end

    if params[:search].present?
      if @type == "ne"
        @filtered_ors = @ors.where(or_no: params[:search])
      else
        @filtered_ors = @ors.where(official_receipt: params[:search])
      end
    else
      @filtered_ors = @ors
    end

    if params[:date_from].present? && params[:date_to].present?
      @filtered_ors = @filtered_ors.where(created_at: params[:date_from].to_date.beginning_of_day..params[:date_to].to_date.end_of_day)
    end

    @pagy_ors, @filtered_ors = pagy(@filtered_ors, items: 25)
  end

  def user_ors
    @type = params[:t]
    @ors = case @type
            when 'enc'
              GroupRemit.where(mis_entry: true).order(created_at: :desc)
            when 'nt'
              GroupRemit.where.not(id: TransmittalOr.with_ors_already).where(mis_entry: true)
            when 'ne'
              Treasury::CashierEntry.posted.includes(:agreement).where.not(or_no: GroupRemit.pluck(:official_receipt))
           end

    if params[:search].present?
      if @type == "ne"
        @filtered_ors = @ors.where(or_no: params[:search])
      else
        @filtered_ors = @ors.where(official_receipt: params[:search])
      end
    else
      @filtered_ors = @ors
    end

    if params[:date_from].present? && params[:date_to].present?
      @filtered_ors = @filtered_ors.where(created_at: params[:date_from].to_date.beginning_of_day..params[:date_to].to_date.end_of_day)
    end

    @filtered_ors = @filtered_ors.where(mis_user: current_user.id)
    @pagy_ors, @filtered_ors = pagy(@filtered_ors, items: 25)
  end
end
