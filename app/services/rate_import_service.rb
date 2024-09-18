class RateImportService
  include SpreadsheetReader

  def initialize(spreadsheet, agreement, current_user)
    @spreadsheet = spreadsheet
    @agreement = agreement
    @current_user = current_user
    @lppi_headers = [
      "COOP NAME",
      "MIN AGE",
      "MAX AGE",
      "EXIT AGE",
      "MIN AMOUNT",
      "MAX AMOUNT",
      "ANNUAL RATE",
      "COOP SERVICE FEE (%)",
      "AGENT SERVICE FEE (%)",
      "NEL",
      "NML",
      "CONTESTABILITY"
    ]
    @gyrt_headers = ["COOP NAME", "BENEFIT TYPE", "MIN AGE", "MAX AGE", "EXIT AGE", "FOR PRINCIPAL AND RANKING BENEFIT TYPES ONLY:\nWITH DEPENDENTS?", "MAIN RIDER", "MAIN RIDER\nCOVERAGE AMOUNT", "RIDER 1", "RIDER 1\nCOVERAGE AMOUNT", "RIDER 2", "RIDER 2\nCOVERAGE AMOUNT", "RIDER 3", "RIDER 3\nCOVERAGE AMOUNT", "RIDER 4", "RIDER 4\nCOVERAGE AMOUNT", "RIDER 5", "RIDER 5\nCOVERAGE AMOUNT"]
  end

  def import
    sheet = if @agreement.plan.acronym == "LPPI"
              {name: "LPPI_RATES", headers: @lppi_headers}
            elsif @agreement.plan.acronym.include?("GYRT")
              {name: "GYRT_RATES", headers: @gyrt_headers}
            end

    headers = extract_headers(@spreadsheet, sheet[:name], 2)

    if headers.nil?
      return "Incorrect/Missing sheet name: #{sheet[:name]}"
    end

    rate_spreadsheet = parse_file(sheet[:name], 'COOP NAME')
    missing_headers = check_missing_headers(sheet[:name], sheet[:headers], headers)
    return missing_headers if missing_headers
    total_rates = rate_spreadsheet.drop(1).count
    progress_counter = 0

    rate_spreadsheet.drop(1).each do |row|
      next if row["COOP NAME"].blank?

      rate = if @agreement.plan.acronym == "LPPI"
               create_lppi_rate(row)
             elsif @agreement.plan.acronym.include?("GYRT")
               create_gyrt_rate(row)
             end

      if rate.save
        progress_counter += 1

      end
    end

    "Successfully imported #{progress_counter} out of #{total_rates} rates"
  end

  private

  def create_lppi_rate(row)
    rate = @agreement.loan_rates.build
    rate.min_age = row["MIN AGE"]
    rate.max_age = row["MAX AGE"]
    rate.min_amount = row["MIN AMOUNT"]
    rate.max_amount = row["MAX AMOUNT"]
    rate.annual_rate = row["ANNUAL RATE"]
    rate.coop_sf = row["COOP SERVICE FEE (%)"]
    rate.agent_sf = row["AGENT SERVICE FEE (%)"]
    rate.nel = row["NEL"]
    rate.nml = row["NML"]
    rate.contestability = row["CONTESTABILITY"]
    rate
  end

  def create_gyrt_rate(row)
    rate = @agreement.agreement_benefits.build
    rate.insured_type = row["BENEFIT TYPE"].to_sym
    rate.min_age = row["MIN AGE"]
    rate.max_age = row["MAX AGE"]
    rate.exit_age = row["EXIT AGE"]
    rate.with_dependent = row["FOR PRINCIPAL AND RANKING BENEFIT TYPES ONLY: WITH DEPENDENTS?"] == "Y" ? true : false
    rate.product_benefits.build(
      benefit: Benefit.find_by(name: row["MAIN RIDER"]),
      coverage_amount: row["MAIN RIDER\nCOVERAGE AMOUNT"].to_d,
      main: true,
      premium: row["PREMIUM"].to_d
    )

    (1..5).each do |i|
      next if row["RIDER #{i}"].blank?
      add_rider(rate, i, row)
    end

    rate
  end

  def add_rider(rate, i, row)
    rate.product_benefits.build(
      benefit: Benefit.find_by(name: row["RIDER #{i}"]),
      coverage_amount: row["RIDER #{i}\nCOVERAGE AMOUNT"].to_d,
      main: false
    )
  end
end
