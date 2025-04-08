class Reports::UndProcessedCsvJob
  include Sidekiq::Job
  include ActionView::Helpers::NumberHelper
  include Reports::Concerns::Downloadable

  def perform(employee_id, date_from, date_to, type, user_id=nil)
    employee = Employee.find(employee_id)
    date_from = Date.parse(date_from)
    date_to = Date.parse(date_to)
    current_user = User.find(user_id)
    process_coverages = ProcessCoverage.get_reports(type, date_from, date_to, current_user)
    save_path = Rails.root.join("public/uploads/employee/report/#{employee_id}", "PROCESSED #{date_from} to #{date_to}.csv")

    # if File.exist?(save_path)
    #   broadcast_download(employee)
    #   return
    # else
    #   employee.delete_uploaded_report
    #   FileUtils.mkdir_p(File.dirname(save_path))
    # end

    delete_file_and_create_path(employee, save_path)

    begin

      report = CSV.generate(headers: true) do |csv|
        csv << ["Code", "O.R. No.", "O.R. Date", "Cooperative", "Plan", "Marketing", "Member Count", "Gross Premium", "Coop Service Fee", "Net Premium", "Region", "Date", "Processor", "Status"]
  
        process_coverages.each do |record|
  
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
        end
      end
  
      File.open(save_path, 'wb') { |file|
        file << report
        employee.update!(report: file)
      }

      sleep 2 # wait for the file to be saved before broadcasting
      broadcast_download(employee)
    rescue => e
      Rails.logger.error("Error generating CSV: #{e.message}")
    end
  end
end
