# app/controllers/reports_controller.rb
class ReportsController < ApplicationController
  def index
    @reports = current_user.reports
  end

  # def create
  #   # Create a pending report record
  #   @report = current_user.reports.create!(
  #     status: :in_progress,
  #     report_type: params[:report_type]
  #   )

  #   # Start the background job
  #   job = GenerateReportJob.perform_later(current_user.id, report_params)

  #   # Store the job ID with the report
  #   @report.update(job_id: job.provider_job_id)

  #   redirect_to reports_path, notice: "Report generation started. You'll be notified when it's ready."
  # end

  def status
    @report = current_user.reports.find(params[:id])
    job_id = @report.job_id
    progress = Redis.new.get("progress:#{job_id}").to_i

    render json: { progress: progress, status: @report.status }
  end
end
