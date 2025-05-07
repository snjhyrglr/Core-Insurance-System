class MemberImportService
  def initialize(spreadsheet, cooperative, current_user, type=nil)
    @spreadsheet = spreadsheet
    @cooperative = cooperative
    @current_user = current_user
    @type = type
    # @required_headers = ["First Name", "Middle Name", "Last Name", "Birthdate", "Gender"]
    @headers = ["No", "Membership Date", "Last Name", "First Name", "Middle Name", "Suffix", "Gender", "Birthdate", "Civil Status", "Branch"]
    @progress = @current_user.create_progress_tracker(progress: 0.0)
  end

  def import
    # headers = extract_headers(@spreadsheet, "Members_Data")
    # headers = extract_headers(@spreadsheet, @type.nil? ? "Members_Data" : @type)

    # if headers.nil?
    #   return "Incorrect/Missing sheet name: Members_Data"
    # end

    # members_spreadsheet = parse_file("Members_Data")
    members_spreadsheet = parse_file(@type.nil? ? "MEMBERS LIST" : @type)

    # missing_headers = find_missing_headers(@required_headers, headers)

    # ! Attributes with Date type should have a format of: yyyy-mm-dd
    # Initialize variables to keep track of member imports
    created_members_counter = 0
    updated_members_counter = 0
    denied_enrollees_counter = 0
    total_members = members_spreadsheet.drop(1).count
    progress_counter = 0

    members_spreadsheet.drop(1).each do |row|
      # Extract member data from CSV row
      member_hash = {
        last_name: sanitize_cell_data(row["Last Name"]),
        first_name: sanitize_cell_data(row["First Name"]),
        middle_name: sanitize_cell_data(row["Middle Name"]),
        suffix: sanitize_cell_data(row["Suffix"]),
        birth_date: row["Birthdate"] == nil ? "0001-01-01" : row["Birthdate"],
        gender: sanitize_cell_data(row["Gender"]),
        civil_status: sanitize_cell_data(row["Civil Status"])
      }

      # Extract cooperative member data from CSV row
      begin
        coop_branch = @cooperative.coop_branches.find_by(name: sanitize_cell_data(row["Branch"]))
        raise ActiveRecord::RecordNotFound, "Coop branch not found: #{row["Branch"]}" if coop_branch.nil?

        coop_member_hash = {
          cooperative_id: @cooperative.id,
          coop_branch_id: coop_branch.id,
          membership_date: row["Membership Date"].presence || Date.today
        }
      rescue ActiveRecord::RecordNotFound => e
        create_denied_enrollee(
          row["First Name"], row["Middle Name"], row["Last Name"], row["Birthdate"],
          e.message, :no_branch
        )
        denied_enrollees_counter += 1
        progress_counter += 1
        update_progress(total_members, progress_counter)
        next
      end


      # Check if a member with the same first name, last name, and birth date already exists
      member = Member.find_or_initialize_by(
        first_name: member_hash[:first_name].to_s.squish,
        last_name: member_hash[:last_name].to_s.squish,
        birth_date: member_hash[:birth_date]
      )

      if member.persisted?
        # check if member is already a coop member
        coop_member = member.coop_members.find_or_initialize_by(cooperative_id: coop_member_hash[:cooperative_id], coop_branch_id: coop_member_hash[:coop_branch_id])

        if coop_member.persisted?
          updated_members_counter += 1
          coop_member.updated_by = @current_user.id
          coop_member.updator_type = @current_user.userable_type
        else
          created_members_counter += 1
          coop_member.created_by = @current_user.id
          coop_member.creator_type = @current_user.userable_type
        end

        coop_member.import_type = :import
        member.update(member_hash)
        coop_member.update(coop_member_hash)
      else
        # If a member does not exist, create a new record
        new_member = Member.create(member_hash)

        begin
          new_coop_member = new_member.coop_members.create(coop_member_hash) if new_member.save!
          new_coop_member.created_by = @current_user.id
          new_coop_member.creator_type = @current_user.userable_type
          new_coop_member.import_type = :import
          created_members_counter += 1 if new_coop_member.save!

        rescue ActiveRecord::RecordInvalid => e
          create_denied_enrollee(row["First Name"], row["Middle Name"], row["Last Name"], row["Birthdate"], e.message, :invalid_details)
          denied_enrollees_counter += 1
          progress_counter += 1
          update_progress(total_members, progress_counter)
          next
        end
      end

      progress_counter += 1
      update_progress(total_members, progress_counter)
    end

    counters = {
      created_members_counter: created_members_counter,
      updated_members_counter: updated_members_counter,
      denied_enrollees_counter: denied_enrollees_counter
    }
  end

  private

  def extract_headers(spreadsheet, sheet_name)
    begin
      spreadsheet.sheet(sheet_name).row(1).map(&:squish)
    rescue RangeError
      return nil
    end
  end

  def parse_file(sheet_name)
    # @spreadsheet.sheet(sheet_name).parse(headers: true).delete_if { |row| row.all?(&:blank?) }

    # Get all rows from the sheet
    begin
      rows = @spreadsheet.sheet(sheet_name).parse

      # Drop the first 15 rows (0-15) to start from row 16
      # Then create hashes with the correct headers
      file = rows[15..-1].map do |row|
        @headers.zip(row).to_h
      end.delete_if { |row| row.values.all?(&:blank?) }
    rescue RangeError
      return nil
    end

    file
  end

  def find_missing_headers(required_headers, headers)
    required_headers - headers
  end

  def update_progress(total, processed_members)
    @progress.update(progress: (processed_members.to_f / total.to_f * 100))
  end

  def create_denied_enrollee(first_name, middle_name, last_name, birthdate, reason, type)
    denied_enrollee = DeniedEnrollee.find_or_initialize_by(
      first_name: first_name,
      last_name: last_name,
      birthdate: birthdate
    )

    denied_enrollee.middle_name = middle_name
    denied_enrollee.reason = reason
    denied_enrollee.concern_type = type
    denied_enrollee.cooperative = @cooperative
    denied_enrollee.save!
  end

  def sanitize_cell_data(row_cell)
    row_cell == nil ? nil : row_cell.to_s.squish
  end
end
