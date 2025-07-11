require 'csv'

class Reports::UndInventoryCsvJob
  include Sidekiq::Job
  include ActionView::Helpers::NumberHelper
  include Reports::Concerns::Downloadable

  sidekiq_options retry: 3

  def perform(current_user_id)
    @current_user = User.find(current_user_id) if current_user_id.present?
    @employee = @current_user.userable
    @report_identifier = "#{@employee.branch.name.upcase} UND INVENTORY - #{Date.today}_#{Time.now.to_i}".gsub('-', '_')
    @jid = self.jid


    initialize_progress_tracker
    @report_job = create_report_job

    begin
      # process_coverages = fetch_process_coverages_with_associations
      members = fetch_members_with_associations
      @total_count = members.count

      generate_csv(members)
      cleanup_resources
      mark_job_as_completed
    rescue StandardError => e
      handle_error(e)
    ensure
      cleanup_resources
    end
  end

  private

  def initialize_progress_tracker
    @redis = Redis.new
    @redis.set("progress:#{@jid}", 0)
    @redis.expire("progress:#{@jid}", 1.day.to_i)
    @last_update_time = Time.now
  end

  def create_report_job
    return nil unless @current_user

    @current_user.reports.create!(
      name: @report_identifier,
      job_id: @jid,
      report_type: :ua_processed,
      status: :in_progress,
      file_path: public_path
    )
  end

  # def fetch_process_coverages_with_associations
  #   # Eagerly load associations to prevent N+1 queries
  #   if @team_pcs.nil?
  #     @employee.get_process_coverages(@type, @date_from, @date_to)
  #   else
  #     ProcessCoverage.get_reports(@type, @date_from, @date_to, @current_user)
  #   end
  # end

  def fetch_members_with_associations
    @employee.branch.get_analysts
  end

  def generate_csv(members)
    FileUtils.mkdir_p(File.dirname(final_path))

    # Open file in write mode and stream output
    File.open(final_path, 'w') do |file|
      file.write(CSV.generate_line(csv_headers))

      members.find_each(batch_size: 100).with_index do |record, i|
        processed = i + 1

        begin
          csv_row = build_csv_row(record)
          file.write(CSV.generate_line(csv_row))
          update_progress(processed, @total_count)
          # Force garbage collection occasionally
          GC.start if (processed % 5000).zero?
        rescue StandardError => e
          Rails.logger.error("Error processing record #{record.id}: #{e.message}")
          Rails.logger.error("Record details: #{record.inspect}")
          raise e  # Re-raise to trigger job failure
        end
      end
    end
  end

  def csv_headers
    ['Name', 'For Process', 'Processed']
  end

  def build_csv_row(record)
    begin
      for_process = record.get_for_process_count
      processed = ProcessCoverage.approved_process_coverage_analyst(record.user).count + ProcessCoverage.denied_process_coverage_analyst(record.user).count

      [
        record.get_fullname,
        for_process,
        processed
      ]
    end
  end

  def update_progress(current, total)
    return unless should_update_progress?(current, total)

    progress = (current.to_f / total * 100).round
    @redis.set("progress:#{@jid}", progress)
    ActionCable.server.broadcast("job_status_#{@jid}", { progress: progress })
    @last_update_time = Time.now

    log_memory_usage if (current % 500).zero?
  end

  def should_update_progress?(current, total)
    current == total || Time.now - @last_update_time > 2
  end

  def log_memory_usage
    memory_mb = `ps -o rss= -p #{Process.pid}`.to_i / 1024
    Rails.logger.info "Memory Usage: #{memory_mb}MB"
  end

  def mark_job_as_completed
    @report_job&.update!(status: :completed, job_done_at: Time.now)
  end

  def handle_error(exception)
    Rails.logger.error("Error generating CSV: #{exception.message}")
    Rails.logger.error(exception.backtrace.join("\n"))
    @report_job&.update!(status: :failed, error_message: exception.message)
  end

  def cleanup_resources
    @redis.del("progress:#{@jid}") if @redis
    GC.start(full_mark: true, immediate_sweep: true) # clean memory
  end

  def final_path
    Rails.root.join("public/uploads/employee/report/#{@employee.id}/#{@report_identifier}.csv")
  end

  def public_path
    "/uploads/employee/report/#{@employee.id}/#{@report_identifier}.csv"
  end
end
