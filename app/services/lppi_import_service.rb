class LppiImportService
  include ActionView::Helpers::NumberHelper

  def initialize(spreadsheet, group_remit, cooperative, current_user)
    @spreadsheet = spreadsheet
    @group_remit = group_remit
    @cooperative = cooperative
    @agreement = @group_remit.agreement
    @current_user = current_user



    @headers = [
      "No", "Certificate No.", "Last Name", "First Name", "Middle Name", "Suffix", "Marital Status", "Birthdate", "Gender",
      "Age", "Sum Insured", "Effectivity Date", "Expiry Date", "Loan Type", "Term", "Gross Premium", "Service Fee", "Net Premium",
      "Unuse Effectivity Date", "Unuse Loan Amount", "Unused Premium"
    ]

    @headers_with_maturity = [
    "No", "Certificate No.", "Last Name", "First Name", "Middle Name", "Suffix", "Marital Status", "Birthdate", "Gender",
    "Age", "Amount of Loan", "Release Date", "Maturity Date", "Sum Insured",
    "Effectivity Date", "Expiry Date", "Loan Type", "Term", "Gross Premium", "Service Fee", "Net Premium",
    "Unuse Effectivity Date", "Unuse Loan Amount", "Unused Premium"
  ]

    @progress_tracker = @group_remit.create_progress_tracker(progress: 0.0)
  end

  def import
    # comment due to risk of multiple duplicate member details specially for typo errors
    # MemberImportService.new(@spreadsheet, @cooperative, @current_user, 'LPPI').import

    initialize_counters_and_arrays
    # headers = extract_headers(@spreadsheet, "Listing")

    # if headers.nil?
    #   return "Incorrect/Missing sheet name: Listing"
    # end
    # binding.pry
    spreadsheet = parse_file("Listing")

    if spreadsheet.nil?
      return "Incorrect template or missing sheet name: Listing"
    end
    # missing_headers = check_missing_headers("Listing", @headers, headers)
    # return missing_headers if missing_headers




    total_members = spreadsheet.drop(1).count
    progress_counter = 0

    spreadsheet.drop(1).each do |row|
      batch_hash = extract_batch_data(row)
      member = find_or_initialize_member(batch_hash)

      next if member.first_name.empty? && member.last_name.empty? || ["NAME OF INSURED / BORROWER", "LAST NAME"].include?(member.last_name)

      unless member.persisted?
        create_denied_member(member, "Unenrolled member.")
        progress_counter += 1
        update_progress(total_members, progress_counter)
        next
      end

      coop_member = @cooperative.coop_members.find_by(member_id: member.id)
      create_batch(member, batch_hash)
      progress_counter += 1
      update_progress(total_members, progress_counter)
    end

    import_result = {
      added_members_counter: @added_members_counter,
      denied_members_counter: @denied_members_counter
    }

  end

  private

  def initialize_counters_and_arrays
    @added_members_counter = 0
    @denied_members_counter = 0
  end

  def extract_headers(spreadsheet, sheet_name)
    begin
      spreadsheet.sheet(sheet_name).row(16).compact.map do |header|
        header.strip
      end
    rescue RangeError
      return nil
    end
  end

  # def parse_file(sheet_name)
  #   begin
  #     rows = @spreadsheet.sheet(sheet_name).parse


  #     # Peek ahead to determine which headers to use
  #     sample_row = rows[14] || []
  #     headers_to_use = sample_row.include?("Maturity Date") ? @headers_with_maturity : @headers

  #     file = rows[14..-1].map do |row|
  #       headers_to_use.zip(row).to_h
  #     end.delete_if { |row| row.values.all?(&:blank?) }

  #   rescue RangeError
  #     return nil
  #   end

  #   file
  # end


  def parse_file(sheet_name)
    begin
      rows = @spreadsheet.sheet(sheet_name).parse

      # Dynamically locate the actual header row by checking for known keywords
      # like "Maturity Date" or "Last Name" within the first few rows.
      header_row_index = rows.find_index do |row|
        row&.include?("Maturity Date") || row&.include?("Last Name")
      end

      return nil unless header_row_index

      sample_row = rows[header_row_index]
      headers_to_use = sample_row.include?("Maturity Date") ? @headers_with_maturity : @headers

      # Map each data row (after the header row) to a hash using the selected headers
      file = rows[(header_row_index)..-1].map do |row|
        headers_to_use.zip(row).to_h
      end.reject { |row| row.values.all?(&:blank?) }

    rescue RangeError => e
      Rails.logger.error("RangeError while parsing file: #{e.message}")
      return nil
    rescue => e
      Rails.logger.error("Unexpected error while parsing file: #{e.class} - #{e.message}")
      raise e
    end

    file
  end


  def check_missing_headers(sheet_name, expected_headers, actual_headers)
    missing_headers = expected_headers - actual_headers
    if missing_headers.any?
      return "The following headers are missing in #{sheet_name}: #{missing_headers.join(', ')}"
    end

    nil
  end

  def extract_batch_data(row)
    {
      certificate_no: capitalize_then_squish(row["Certificate No."]),
      last_name: capitalize_then_squish(row["Last Name"]),
      first_name: capitalize_then_squish(row["First Name"]),
      middle_name: capitalize_then_squish(row["Middle Name"]),
      marital_status: capitalize_then_squish(row["Marital Status"]),
      suffix: capitalize_then_squish(row["Suffix"]),
      birth_date: parse_date(row["Birthdate"]),
      gender: capitalize_then_squish(row["Gender"]),
      release_date: parse_date(row["Release Date"]),
      maturity_date: parse_date(row["Maturity Date"]),
      sum_insured: row["Sum Insured"].to_f,
      effectivity_date: parse_date(row["Effectivity Date"]),
      expiry_date: parse_date(row["Expiry Date"]),
      loan_type: row["Loan Type"],
      premium: row["Gross Premium"].to_f,
      unused_eff_date: parse_date(row["Unuse Effectivity Date"]),
      unused_loan_amount: row["Unuse Loan Amount"].to_f,
      unused_prem: row["Unused Premium"].to_f
    }
  end

  def capitalize_then_squish(value)
    value.to_s.squish.upcase
  end

  def parse_date(date_value)
    return nil if date_value.blank?

    # If it's already a Date object, return it
    return date_value if date_value.is_a?(Date)

    # Convert to string and clean it up
    date_string = date_value.to_s.strip

    begin
      # Try parsing with Date.parse first (handles most common formats)
      return Date.parse(date_string)
    rescue ArgumentError
      # If Date.parse fails, try specific formats
      begin
        # Try MM/DD/YYYY format
        if date_string.match?(/^\d{1,2}\/\d{1,2}\/\d{4}$/)
          parts = date_string.split('/')
          day, month, year = parts[0].to_i, parts[1].to_i, parts[2].to_i
          # If day > 12, assume DD/MM/YYYY, otherwise MM/DD/YYYY
          if day > 12 && day <= 31 && month <= 12
            return Date.strptime(date_string, '%d/%m/%Y')
          else
            return Date.strptime(date_string, '%m/%d/%Y')
          end
        end

        # Try MM-DD-YYYY format
        if date_string.match?(/^\d{1,2}-\d{1,2}-\d{4}$/)
          return Date.strptime(date_string, '%m-%d-%Y')
        end

        # If all else fails, log the error and return default date
        Rails.logger.warn("Failed to parse date: #{date_string}")
        return Date.parse("0001-01-01") # Default invalid date as used in the codebase

      rescue ArgumentError => e
        Rails.logger.warn("Failed to parse date with specific formats: #{date_string}. Error: #{e.message}")
        return Date.parse("0001-01-01") # Default invalid date as used in the codebase
      end
    end
  end

  def find_or_initialize_member(batch_hash)
    @cooperative.members.find_or_initialize_by(
      first_name: batch_hash[:first_name],
      last_name: batch_hash[:last_name],
      # middle_name: batch_hash[:middle_name],
      birth_date: batch_hash[:birth_date]
    )
  end

  def create_denied_member(member, reason, effectivity = nil)
    if member.instance_of?(MemberDependent)
      age = member.age
    else
      age = member.birth_date.nil? ? 0 : member.age
    end

    # age = member.instance_of?(MemberDependent) ? member.age : member.age(effectivity)
    denied_enrollee = DeniedEnrollee.find_by(first_name: member.first_name, last_name: member.last_name, birthdate: member.birth_date)
    denied_member = DeniedMember.find_or_create_by!(
      last_name: member.last_name,
      first_name: member.first_name,
      middle_name: member.middle_name,
      age: member.birth_date.nil? ? 0 : age,
      group_remit: @group_remit
    )
    denied_member.reason = denied_enrollee.present? ? denied_enrollee.reason : reason
    denied_member.save!

    increment_denied_members_counter
  end

  def increment_denied_members_counter
    @denied_members_counter += 1
  end

  def increment_added_members_counter
    @added_members_counter += 1
  end

  def update_progress(total, processed_members)
    @progress_tracker.update(progress: (processed_members.to_f / total.to_f) * 100)
  end

  def check_member_birth_date(batch)
    date_checker = Date.parse("0001-01-01")

    batch.batch_remarks.create!(remark: "Please verify member's birth date (0001-01-01).", user: @current_user.userable) if batch.coop_member.member.birth_date == date_checker
  end

  def create_batch(member, batch_hash)
    creator_id = @current_user.id
    creator_type = @current_user.userable.class.name

    coop_member = member.coop_members.find_by(cooperative: @cooperative)
    loan_type = LoanInsurance::Loan.find_by(name: batch_hash[:loan_type])

    if @current_user.is_mis?
      active_loans = coop_member.loan_batches.approved.where(expiry_date: batch_hash[:effectivity_date]..).where.not(status: :terminated)
    else
      active_loans = coop_member.loan_batches.approved.where.not(status: [:terminated, :expired])
    end

    # if batch_hash[:reference_id].present?
    #   unused = active_loans.find_by(reference_id: batch_hash[:reference_id])
    # end

    if @agreement.unusable? && batch_hash[:unused_eff_date].present? || batch_hash[:unused_loan_amount].present? && (batch_hash[:unused_loan_amount].to_f > 0)
      unused = active_loans.find_by(loan_amount: batch_hash[:unused_loan_amount], effectivity_date: batch_hash[:unused_eff_date])

      if unused.nil? && !@current_user.is_mis? && !@group_remit.is_old_process?
        create_denied_member(member, "No existing loan with amount #{number_with_precision(batch_hash[:unused_loan_amount], :precision => 2, :delimiter => ',')} and effectivity date #{batch_hash[:unused_eff_date]&.strftime('%b %d, %Y')}. Please check and input manually.")
        return
      end
    # else
    #   if @agreement.unusable? && batch_hash[:unused_prem].present? && !batch_hash[:unused_eff_date].present?

    #   end
    end

    new_batch = @group_remit.batches.find_or_initialize_by(
                  coop_member_id: coop_member.id,
                  effectivity_date: batch_hash[:effectivity_date].presence,
                  expiry_date: batch_hash[:expiry_date].presence,
                  date_release: batch_hash[:release_date].presence,
                  date_mature: batch_hash[:maturity_date].presence,
                  loan_amount: batch_hash[:sum_insured],
                  loan: loan_type,
                  unused_loan_id: (unused.present?) ? unused.id : nil
                )

    new_batch.creator_id = creator_id
    new_batch.creator_type = creator_type
    new_batch.reference_no = batch_hash[:certificate_no]

    if @current_user.is_coop_user? && !@current_user.userable.admin?
      if coop_member.coop_branch_id != @current_user.userable.coop_branch_id
        create_denied_member(member, "You are not allowed to upload members from a different branch.")
        return # <--- This stops the rest of the method from continuing
      end
    end

    result = case @group_remit.agreement.plan.acronym
              when "SII"
                new_batch.sii_process_batch(
                mis_user_and_old_process? ? batch_hash[:premium] : nil,
                @current_user,
                mis_user_and_old_process? ? batch_hash[:unused_prem] : nil
                )
              else
                new_batch.process_batch(
                  mis_user_and_old_process? ? batch_hash[:premium] : nil,
                  @current_user,
                  # mis_user_and_old_process? ? batch_hash[:unused_prem] : nil
                  batch_hash[:unused_prem].present? ? batch_hash[:unused_prem] : nil
                )
              end


    if @current_user.is_coop_user?
        coop_input = CoopInputStatus.find_or_initialize_by(
          group_remit_id: @group_remit.id,
          coop_branch_id: coop_member.coop_branch.present? ? coop_member.coop_branch.id : @current_user.userable.coop_branch_id,
          cooperative: coop_member.cooperative,
          )

          coop_input.status = :pending
          coop_input.save!

    end

    if result == :no_rate_for_age && !@group_remit.is_old_process?
      create_denied_member(member, "No rate available for members with age: #{new_batch.age}. Please contact Administrator")
    elsif result == :no_rate_for_amount && !@group_remit.is_old_process?
      create_denied_member(member, "No rate available for members age #{new_batch.age} and sum insured #{number_to_currency(batch_hash[:sum_insured].to_f, unit: "")}. Please contact Administrator")
    elsif result == :no_dates
      create_denied_member(member, "Missing effectivity date or expiry date.")
    else
      begin
        new_batch.check_fme(@current_user) if new_batch.save!
        new_batch.batch_remarks.create!(remark: "No rate available for this coverage", user: @current_user.userable) if result != true

        check_member_birth_date(new_batch)
        increment_added_members_counter
      rescue ActiveRecord::RecordInvalid => e
        message = if e.message == "Validation failed: Loan amount can't be blank, Rate must exist"
                    "Sum Insured cannot be blank"
                  else
                    e.message
                  end

        create_denied_member(member, message)
      rescue ActiveRecord::StatementInvalid => e
        create_denied_member(member, e.message.gsub("Mysql2::Error: ", "").gsub(" at row 1", ""))
      end
    end
  end

  def mis_user_and_old_process?
    @current_user.is_mis? && @group_remit.is_old_process?
  end
end
