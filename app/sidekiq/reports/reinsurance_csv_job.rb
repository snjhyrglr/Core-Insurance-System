class Reports::ReinsuranceCsvJob
  include Sidekiq::Job
  include ActionView::Helpers::NumberHelper
  include Reports::Concerns::Downloadable

  def perform(employee_id, date_from, date_to, ri_id)
    employee = Employee.find(employee_id)
    @ri = Reinsurance.find(ri_id)
    save_path = Rails.root.join("public/uploads/employee/report/#{date_from} to #{date_to}_RI_a.csv")


    delete_file_and_create_path(employee, save_path)
    set_ri_members
    

    begin
      report = CSV.generate(headers: true, encoding: "UTF-8") do |csv|
        header_row = ["Coverage Code", "Cooperative", "CoopMember Code", "Member Code", "Last Name", "First Name", "MI", "Suffix", "Birthday", "Age", "Gender", "Effectivity", "Expiry", "Terms", "Loan Amount", "Premium", "RI Effect", "RI Expire", "RI Terms", "O.R. No.", "O.R. Date", "URD Status", "Cov Status", "R.I. Date", "Terminated due to unused", "Fully paid Date"]
        csv << header_row

        @ri_members.each do |ri_member|
          ri_member.reinsurance_batches.each do |ri_batch|
            csv << [
              ri_batch.batch&.id,
              ri_batch.batch&.coop_member&.cooperative,
              ri_batch.batch&.coop_member.id,
              ri_member.member.id,
              ri_member.member&.last_name,
              ri_member.member&.first_name,
              ri_member.member&.middle_name,
              ri_member.member&.suffix,
              ri_member.member&.birth_date,
              ri_batch.batch&.age,
              ri_member.member&.gender,
              ri_batch.batch&.effectivity_date,
              ri_batch.batch&.expiry_date,
              ri_batch.batch&.terms,
              ri_batch.batch&.loan_amount,
              ri_batch.batch&.premium_due,
              ri_batch&.ri_effectivity,
              ri_batch&.ri_expiry,
              ri_batch&.ri_terms,
              ri_batch&.batch&.get_or_number,
              ri_batch&.batch&.get_or_date,
              ri_batch&.batch&.insurance_status,
              ri_batch&.batch&.status,
              ri_batch.ri_date
            ]

          end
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