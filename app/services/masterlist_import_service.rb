class MasterlistImportService
  include SpreadsheetReader

  def initialize(spreadsheet, agreement, current_user)
    @spreadsheet = spreadsheet
    @agreement = agreement
    @current_user = current_user
    @headers = ["LAST NAME", "FIRST NAME", "MIDDLE NAME", "BIRTHDATE", "GENDER", "MEMBERSHIP DATE", "ADDRESS"]
    @cooperative = @agreement.cooperative
  end

  def import
    headers = extract_headers(@spreadsheet, "MASTERLIST")

    if headers.nil?
      return "Incorrect/Missing sheet name: MASTERLIST"
    end

    spreadsheet = parse_file("MASTERLIST")
    missing_headers = check_missing_headers("MASTERLIST", @headers, headers)

    return missing_headers if missing_headers

    # Initialize an array to store results
    success = 0
    failed = 0

    spreadsheet.drop(1).each do |row|
      member_hash = extract_member_data(row)
      member = find_or_create_member(member_hash)

      begin
        ActiveRecord::Base.transaction do
          member.street = member_hash[:address].to_s.squish if member.full_address.empty?
          member.gender = member_hash[:gender]
          member.save!
          # Find or initialize the coop_member record
          coop_branch = @cooperative.coop_branches.find_by(name: member_hash[:branch])
          raise ActiveRecord::RecordNotFound, "Coop branch: #{member_hash[:branch]} not found" if coop_branch.nil? && member_hash[:branch].present?

          coop_member = member.coop_members.find_or_initialize_by(cooperative: @cooperative, coop_branch: coop_branch)
          coop_member.transferred = true
          coop_member.membership_date = member_hash[:membership_date]
          coop_member.save!

          # Find or initialize the masterlist_record
          masterlist_record = AgreementsCoopMember.find_or_initialize_by(
            coop_member: coop_member,
            agreement: @agreement,
            status: "transferred"
          )
          masterlist_record.save!
        end

        success += 1
      rescue ActiveRecord::RecordInvalid => e
        failed += 1
        create_denied_member(member, e.message)
      rescue ActiveRecord::RecordNotFound => e
        failed += 1
        create_denied_member(member, e.message)
      rescue StandardError => e
        failed += 1
        create_denied_member(member, "Unexpected error: #{e.message}")
      end
    end

    # Return or process the results after the loop
    {success: success, failed: failed}
  end

  private

  def extract_member_data(row)
    {
      first_name: row["FIRST NAME"].to_s.squish.upcase,
      middle_name: row["MIDDLE NAME"].to_s.squish.upcase,
      last_name: row["LAST NAME"].to_s.squish.upcase,
      birthdate: row["BIRTHDATE"].nil? ? "0001-01-01" : row["BIRTHDATE"],
      gender: row["GENDER"].to_s.squish.upcase,
      membership_date: row["MEMBERSHIP DATE"].nil? ? Date.today : row["MEMBERSHIP DATE"],
      address: row["ADDRESS"].to_s.squish,
      branch: row["BRANCH"].to_s.squish
    }
  end

  def find_or_create_member(member_hash)
    @cooperative.members.find_or_create_by(
      first_name: member_hash[:first_name],
      last_name: member_hash[:last_name],
      birth_date: member_hash[:birthdate]
    )
  end

  def create_denied_member(member, reason)
    DeniedMember.create!(agreement: @agreement, last_name: member.last_name, first_name: member.first_name, middle_name: member.middle_name, reason: reason)
  end
end
