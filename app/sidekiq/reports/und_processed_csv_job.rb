require 'csv'
require 'tempfile'

class Reports::UndProcessedCsvJob
  include Sidekiq::Job
  include ActionView::Helpers::NumberHelper
  include Reports::Concerns::Downloadable

  def perform(employee_id, date_from, date_to, type, user_id = nil)
    employee = Employee.find(employee_id)
    current_user = User.find(user_id)
    process_coverages = ProcessCoverage.get_reports(type, date_from, date_to, current_user)
    report_identifier = "processed_coverages_#{Date.today}_#{Time.now.to_i}".gsub("-", "_")

    final_dir = Rails.root.join("public/uploads/employee/report/#{employee_id}")
    final_path = File.join(final_dir, "#{report_identifier}.csv")
    public_path = "/uploads/employee/report/#{employee_id}/#{report_identifier}.csv"

    FileUtils.mkdir_p(final_dir)

    redis = Redis.new
    redis.set("progress:#{self.jid}", 0)
    redis.expire("progress:#{self.jid}", 1.day.to_i)

    report_job = nil

    begin
      report_job = current_user.reports.create!(
        name: report_identifier,
        job_id: self.jid,
        report_type: :ua_processed,
        status: :in_progress,
        file_path: public_path
      )

      Tempfile.create(["report_tmp", ".csv"]) do |temp_file|
        CSV.open(temp_file.path, "w", headers: true) do |csv|
          csv << ["Code", "O.R. No.", "O.R. Date", "Cooperative", "Plan", "Marketing", "Member Count", "Gross Premium", "Coop Service Fee", "Net Premium", "Region", "Date", "Processor", "Status"]

          process_coverages.each_with_index do |record, i|
            agreement = record.group_remit&.agreement

            csv << [
              record.id,
              record.group_remit&.official_receipt,
              record.group_remit&.or_date,
              record.group_remit&.cooperative,
              agreement&.plan,
              agreement&.agent,
              record.group_remit&.count_batches,
              record.group_remit&.total_premium_paid("all"),
              record.group_remit&.total_coop_comm("all"),
              record.group_remit&.total_premium_due("all"),
              agreement&.cooperative&.geo_region,
              record.created_at,
              record&.processor,
              record.status
            ]

            # Update progress every 100 or on last record
            if (i % 100).zero? || i + 1 == process_coverages.size
              progress = ((i + 1).to_f / process_coverages.size * 100).round
              redis.set("progress:#{self.jid}", progress)
              ActionCable.server.broadcast("job_status_#{self.jid}", { progress: progress })
            end
          end
        end

        # Move finished file to final destination
        FileUtils.mv(temp_file.path, final_path)
      end

      redis.del("progress:#{self.jid}")
      report_job.update!(status: :completed, job_done_at: Time.now)
    rescue => e
      Rails.logger.error("Error generating CSV: #{e.message}")
      report_job.update!(status: :failed) if report_job.present?
    end
  end
end
