require 'csv'

class Reports::UndProcessedCsvJob
  include Sidekiq::Job
  include ActionView::Helpers::NumberHelper
  include Reports::Concerns::Downloadable

  sidekiq_options retry: 3

  def perform(employee_id, date_from, date_to, type, user_id = nil, team = nil)
    @employee = Employee.find(employee_id)
    @current_user = User.find(user_id) if user_id.present?
    @date_from = date_from
    @date_to = date_to
    @type = type
    @team_pcs = team
    @report_identifier = "processed_coverages_#{Date.today}_#{Time.now.to_i}".gsub('-', '_')
    @jid = self.jid


    initialize_progress_tracker
    @report_job = create_report_job

    begin
      process_coverages = fetch_process_coverages_with_associations
      @total_count = process_coverages.count

      generate_csv(process_coverages)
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

  def fetch_process_coverages_with_associations
    # Eagerly load associations to prevent N+1 queries\
    if @team_pcs.nil?
      ProcessCoverage.get_reports(@type, @date_from, @date_to, @current_user)
    else
      ProcessCoverage.analyst_get_reports(@type, @date_from, @date_to, @current_user)
    end
  end

  def generate_csv(process_coverages)
    FileUtils.mkdir_p(File.dirname(final_path))

    # Open file in write mode and stream output
    File.open(final_path, 'w') do |file|
      file.write(CSV.generate_line(csv_headers))

      process_coverages.find_each(batch_size: 100).with_index do |record, i|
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
    ['Code', 'Reference#', 'Invoice No.', 'Invoice Date', 'Effectivity', 'Expiry', 'Cooperative', 'Plan', 'Marketing',
     'Member Count', 'Gross Premium', 'Coop Service Fee', 'Unused', 'Net Premium',
     'Region', 'Date', 'Processor', 'Process Date', 'Status', 'MIS Status', 'C.R.', 'Old Process?']
  end

  def build_csv_row(record)
    begin
      group_remit = record.group_remit
      agreement = group_remit&.agreement
      invoice = record.get_or_number
      invoice_date = record.get_or_date
      receipts = group_remit&.cashier_entries&.flat_map do |entry|
        if entry&.payment_receipts&.present?
          entry&.payment_receipts&.map do |cr|
            "#{cr.to_s} - #{cr.receipt_date}" # or just cr.receipt_no if you want only the number
          end
        else
          ['NO C.R.']
        end
      end
      effectivity = agreement&.plan&.acronym == 'LPPI' ? record&.get_lppi_effective : group_remit&.effectivity_date
      expiry = agreement&.plan&.acronym == 'LPPI' ? record&.get_lppi_expiry : group_remit&.expiry_date
      old_process = group_remit&.is_old_process? ? true : false
      [
        record.id,
        group_remit&.name,
        invoice,
        invoice_date,
        effectivity,
        expiry,
        group_remit&.cooperative,
        agreement&.plan,
        agreement&.agent,
        group_remit&.count_batches,
        # group_remit&.total_premium_paid("all")
        group_remit&.is_old_process? ? group_remit&.old_process_gross_premium : group_remit&.total_premium,
        # group_remit&.total_coop_comm("all"),
        group_remit&.is_old_process? ? group_remit&.coop_comm_system_prem : group_remit&.total_coop_comm('all'),
        group_remit&.total_unused_prem('all'),
        group_remit&.is_old_process? ? group_remit&.total_net_premium('all') : group_remit&.total_premium_paid('all'),
        agreement&.cooperative&.geo_region,
        record.created_at,
        record&.processor,
        record.process_date,
        record.status,
        record.group_remit&.status,
        receipts,
        old_process
      ]
    rescue StandardError => e
      Rails.logger.error("Error building CSV row for record #{record.id}: #{e.message}")
      Rails.logger.error("Group remit present: #{!group_remit.nil?}")
      Rails.logger.error("Agreement present: #{!agreement.nil?}")
      raise e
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
