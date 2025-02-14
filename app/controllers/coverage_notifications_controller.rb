class CoverageNotificationsController < ApplicationController
  before_action :set_coverage_notification, only: %i[ show edit update destroy ]

  # GET /coverage_notifications
  def index
    @coverage_notifications = CoverageNotification.all
  end

  # GET /coverage_notifications/1
  def show
  end

  # GET /coverage_notifications/new
  def new
    @coverage_notification = CoverageNotification.new
  end

  # GET /coverage_notifications/1/edit
  def edit
  end

  # POST /coverage_notifications
  def create
    @coverage_notification = CoverageNotification.new(coverage_notification_params)

    if @coverage_notification.save
      redirect_to @coverage_notification, notice: "Coverage notification was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /coverage_notifications/1
  def update
    if @coverage_notification.update(coverage_notification_params)
      redirect_to @coverage_notification, notice: "Coverage notification was successfully updated.", status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /coverage_notifications/1
  def destroy
    @coverage_notification.destroy
    redirect_to coverage_notifications_url, notice: "Coverage notification was successfully destroyed.", status: :see_other
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_coverage_notification
      @coverage_notification = CoverageNotification.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def coverage_notification_params
      params.require(:coverage_notification).permit(:coverageable_id)
    end
end
