class AgreementImportService
  include SpreadsheetReader

  def initialize(spreadsheet, current_user)
    @spreadsheet = spreadsheet
    @current_user = current_user
    @agreement_headers = [
      "COOP NAME", "AGENT NAME", "COMMISION TYPE", "TERRITORY",
      "TRANSFERRED BUSINESS?", "TRANSFERRED DATE", "PREVIOUS PROVIDER",
      "PLAN TYPE", "MIN AGE", "MAX AGE", "EXIT AGE", "CONTESTABILITY",
      "WITH UNUSED PREM?", "WITH MARK UP?", "CLAIM TYPE:\nLIFE",
      "CLAIM TYPE:\nHOSPITAL CONFINEMENT", "CLAIM TYPE:\nMEDICAL ASSISTANCE",
      "CLAIM TYPE:\nAWOL", "COOP SF (%)", "COOP SF (%) OVERAGE",
      "AGENT SF (%)", "AGENT SF (%) OVERAGE",
      "<html><b>GYRT PLANS ONLY:</b><b>\nANNIVERSARY TYPE</b></html>",
      "<html><b>GYRT PLANS ONLY:</b><b>\nANNIVERSARY DATE(S)</b></html>",
      "SPECIAL ARRANGEMENTS"
    ]
  end

  def import
    agreement_headers = extract_headers(@spreadsheet, "MOA_PARAMS", 2)

    if agreement_headers.nil?
      return "Incorrect/Missing sheet name: MOA_PARAMS"
    end

    agreement_spreadsheet = parse_file("MOA_PARAMS", 'COOP NAME')
    missing_agreement_headers = check_missing_headers("MOA_PARAMS", @agreement_headers, agreement_headers)
    return missing_agreement_headers if missing_agreement_headers
    total_agreements = agreement_spreadsheet.drop(1).count
    progress_counter = 0

    agreement_spreadsheet.drop(1).each do |row|
      coop = Cooperative.find_by(name: row["COOP NAME"])
      plan = case row["PLAN TYPE"]
              when "GYRT (Simple)" then Plan.find_by(acronym: "GYRT")
              when "GYRT FAMILY (w/dependent)" then Plan.find_by(acronym: "GYRTFR")
              when "GYRT RANKING (w/different options)" then Plan.find_by(acronym: "GYRTBR")
              when "LPPI" then Plan.find_by(acronym: "LPPI")
             end

      territory = case row["TERRITORY"]
                    when "CDO" then 5
                    when "DAVAO" then 4
                    when "NORTH LUZON" then 2
                    when "ILOILO" then 3
                    when "QUEZON CITY" then 1
                  end

      agent_array = row["AGENT NAME"].split(",").map(&:strip)
      agent = Agent.find_by(last_name: agent_array.first, first_name: agent_array.last)

      agreement = Agreement.find_or_initialize_by(cooperative: coop, plan: plan)

      if agreement.persisted?
        DeniedAgreement.create!(cooperative: coop, reason: "Agreement already exists", plan: plan)
        next
      end

      agreement.agent = agent
      agreement.comm_type = row["COMMISION TYPE"] == "GROSS" ? "Gross Commission" : "Net Commission"
      agreement.emp_agreements.build(employee: @current_user.userable, team: Team.find(territory))
      agreement.transferred = row["TRANSFERRED BUSINESS?"] == "Y" ? true : false
      agreement.transferred_date = row["TRANSFERRED DATE"] if row["TRANSFERRED DATE"].present?
      agreement.previous_provider = row["PREVIOUS PROVIDER"]
      agreement.entry_age_from = row["MIN AGE"].to_i
      agreement.entry_age_to = row["MAX AGE"].to_i
      agreement.exit_age = row["EXIT AGE"].to_d
      agreement.contestability = row["CONTESTABILITY"].to_i
      agreement.unusable = row["WITH UNUSED PREM?"] == "Y" ? true : false
      agreement.with_markup = row["WITH MARK UP?"] == "Y" ? true : false
      agreement.coop_sf = row["COOP SF (%)"].to_d
      agreement.agent_sf = row["AGENT SF (%)"].to_d
      agreement.anniversary_type = row["<html><b>GYRT PLANS ONLY:</b><b>\nANNIVERSARY TYPE</b></html>"]&.titleize
      agreement.special_arrangements.build(arrangement: row["SPECIAL ARRANGEMENTS"])
      anniv_dates = row["<html><b>GYRT PLANS ONLY:</b><b>\nANNIVERSARY DATE(S)</b></html>"]&.split(",")&.map(&:strip)

      if anniv_dates.present?
        anniv_dates.each do |d|
          agreement.anniversaries.build(anniversary_date: d, name: d.to_date.strftime("%B %d"))
        end
      end

      if row["CLAIM TYPE:\nLIFE"] == "Y"
        agreement.claim_type_agreements.build(claim_type_id: 1)
      end

      if row["CLAIM TYPE:\nHOSPITAL CONFINEMENT"] == "Y"
        agreement.claim_type_agreements.build(claim_type_id: 2)
      end

      if row["CLAIM TYPE:\nMEDICAL ASSISTANCE"] == "Y"
        agreement.claim_type_agreements.build(claim_type_id: 3)
      end

      if row["CLAIM TYPE:\nAWOL"] == "Y"
        agreement.claim_type_agreements.build(claim_type_id: 4)
      end

      if agreement.save
        progress_counter += 1
      else
        DeniedAgreement.create!(cooperative: coop, plan: plan, reason: agreement.errors.full_messages.join(", "))
      end
    end

    "Successfully imported #{progress_counter} out of #{total_agreements} agreements"
  end
end
