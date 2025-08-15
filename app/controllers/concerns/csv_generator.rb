# app/controllers/concerns/csv_generator.rb

module CsvGenerator
  include ApplicationHelper
  include ActionView::Helpers::NumberHelper

  extend ActiveSupport::Concern
  def generate_csv(data, filename, balance = nil)
    case data.first.class.name
    when "GeneralLedger"
      csv_data = account_ledger(data, balance)
    when "ProcessCoverage"
      csv_data = und_data(data)
    else
      csv_data = generic_data(data)
    end

    send_data csv_data, filename: "#{filename}.csv", type: "text/csv"
  end

  def or_csv(data, filename)
    csv_data = or_data(data)

    send_data csv_data, filename: "#{filename}.csv", type: "text/csv"
  end

  def ri_generate_csv(data, filename, ri_start, ri_end)
    csv_data = ri_data(data, ri_start, ri_end)

    send_data csv_data, filename: "#{filename}.csv", type: "text/csv"
  end

  def lppi_summary_csv(data, filename, unusable = false, process_coverage=nil)
    if process_coverage.present?
      csv_data = lppi_report(data, unusable, process_coverage)
    else
      csv_data = lppi_report(data, unusable)
    end

    send_data csv_data, filename: "#{filename}.csv", type: "text/csv"
  end

  def gyrt_summary_csv(data, filename)
    csv_data = gyrt_report(data)

    send_data csv_data, filename: "#{filename}.csv", type: "text/csv"
  end

  def deficiency_csv(data, filename, type)
    csv_data = deficiency_report(data, type)
    send_data csv_data, filename: "#{filename}.csv", type: "text/csv"
  end

  def or_data(data)
    csv_data = CSV.generate(headers: true) do |csv|
      csv << ["O.R. No.", "O.R. Date", "Cooperative", "Marketing", "Plan", "Premium Due", "Service Fee", "Unused Premium", "Premium Paid"]

      data.each do |d|
        # d.includes(agreement: :plan)
        plan = d.agreement&.plan&.present? ? d&.agreement&.plan : d&.particulars

        csv << [
          d&.official_receipt,
          view_context.month_day_year(d&.or_date),
          d&.agreement&.cooperative,
          d&.agreement&.agent,
          plan,
          d&.total_premium_due("all"),
          d&.total_coop_comm("all"),
          d&.total_unused_prem("all"),
          d&.total_premium_paid("all")
          # d&.branch&.name
        ]
      end
    end

    csv_data
  end

  def generic_data(data)
    rejected_attributes = %w[id created_at updated_at group_remit_id]

    csv_data = CSV.generate(headers: true) do |csv|
      csv << data.first.attributes.keys.reject { |key| rejected_attributes.include?(key) }

      data.each do |record|
        values = record.attributes.reject { |key, value| rejected_attributes.include?(key) }
        csv << values
      end
    end

    csv_data
  end

  def account_ledger(data, balance)
    csv_data = CSV.generate(headers: true) do |csv|
      csv << ["Initial Balance", number_to_currency(balance, unit: "")]
      csv << ["Reference", "Date", "Payee", "Description", "Debit", "Credit", "Balance"]

      data.each do |record|
        debit = record.debit? ? record.amount : 0
        credit = record.credit? ? record.amount : 0
        balance += debit - credit

        csv << [record.ledgerable.reference, record.transaction_date.strftime("%B %d, %Y"), record.payee, record.description, number_to_currency(debit, unit: ""), number_to_currency(credit, unit: ""), number_to_currency(balance, unit: "")]
      end

      csv << ["End Balance", number_to_currency(balance, unit: "")]
    end

    csv_data
  end

  def und_data(data)
    csv_data = CSV.generate(headers: true) do |csv|
      csv << ["Code", "O.R. No.", "O.R. Date", "Cooperative", "Plan", "Marketing", "Member Count", "Gross Premium", "Coop Service Fee", "Net Premium", "Region", "Date", "Processor", "Status"]

      data.each do |record|

        agreement = record.group_remit&.agreement

        csv << [
          record.id,
          record.group_remit&.official_receipt,
          view_context.month_day_year(record.group_remit&.or_date),
          record.group_remit&.cooperative,
          agreement&.plan,
          agreement&.agent,
          record.group_remit&.count_batches,
          record.group_remit&.total_premium_paid("all"),
          record.group_remit&.total_coop_comm("all"),
          record.group_remit&.total_premium_due("all"),
          agreement&.cooperative&.geo_region,
          view_context.month_day_year(record.created_at),
          record&.processor,
          record.status
        ]
      end
    end

    csv_data
  end

  def ri_data(data, ri_start, ri_end)
    # raise 'errors'
    # months = (ri_start..ri_end).map { |d| d.strftime("%B") }.uniq
    csv_data = CSV.generate(headers: true) do |csv|
      header_row = ["Coverage Code", "Cooperative", "CoopMember Code", "Member Code", "Last Name", "First Name", "MI", "Suffix", "Birthday", "Age", "Gender", "Effectivity", "Expiry", "Terms", "Loan Amount", "Premium", "RI Effect", "RI Expire", "RI Terms", "O.R. No.", "O.R. Date", "URD Status", "R.I. Date", "Terminated due to unused", "Fully paid Date"]
      csv << header_row

      data.each do |record|
        monthly_total = []
        record.reinsurance_batches.each do |ri_batch|
          csv << [
            ri_batch.batch&.id,
            ri_batch.batch&.coop_member&.cooperative,
            ri_batch.batch&.coop_member.id,
            record.member.id,
            record.member&.last_name,
            record.member&.first_name,
            record.member&.middle_name,
            record.member&.suffix,
            record.member&.birth_date,
            ri_batch.batch&.age,
            record.member&.gender,
            ri_batch.batch&.effectivity_date,
            ri_batch.batch&.expiry_date,
            ri_batch.batch&.terms,
            ri_batch.batch&.loan_amount,
            ri_batch.batch&.premium_due,
            ri_batch&.ri_effectivity,
            ri_batch&.ri_expiry,
            ri_batch&.ri_terms,
            ri_batch&.batch&.get_or_number,
            ri_batch&.batch&.get_or_date
          ]
        end
      end
    end
    csv_data
  end

  def lppi_report(data, unusable = false, process_coverage=nil)
    is_group_remit = data.class == LoanInsurance::GroupRemit

    # raise 'errors'
    total_net = 0.0
    total_gross = 0.0
    total_unused = 0.0
    total_coop_sf = 0.0

    csv_data = CSV.generate(headers: true) do |csv|

      if current_user.userable_type == "Employee"
        und_header(csv, process_coverage) if process_coverage.present?
      end

      plan_name = if is_group_remit
                    data.agreement&.plan&.name
                  else
                    data.find { |batch| batch.agreement&.plan&.name.present? }&.agreement&.plan&.name
                  end

      unusable = plan_name != "SAVINGS INCENTIVE INSURANCE"


      if plan_name == "SAVINGS INCENTIVE INSURANCE"
        header_row = ["No.", "Branch", "Last Name", "First Name", "MI", "Suffix", "Birthdate", "Age", "Gender", "Sum Insured", "-", "Effectivity", "Expiry", "Terms", "Status", "Gross Prem", unusable ? "Unuse Prem" : nil, "Coop SF", "Net Prem"]
      else
        header_row = ["No.", "Branch", "Last Name", "First Name", "MI", "Suffix", "Birthdate", "Age", "Gender", "Loan Amount", "Loan Type", "Effectivity", "Expiry", "Terms", "Status", "Gross Prem", unusable ? "Unuse Prem" : nil, "Coop SF", "Net Prem"]
      end


      # header_row = ["No.", "Branch", "Last Name", "First Name", "MI", "Suffix", "Birthdate", "Age", "Gender", "Loan Amount", "Loan Type", "Effectivity", "Expiry", "Terms", "Status", "Gross Prem", unusable ? "Unuse Prem" : nil, "Coop SF", "Net Prem"]
      csv << header_row

      data = data.sort_by { |record| record.coop_member&.coop_branch&.name&.to_s&.downcase || '' } unless is_group_remit

      if current_user.is_coop_user? &&  !current_user.userable.admin?

        coop = current_user.userable.cooperative

        if coop.consolidated_remittance
          data = data.select { |d| d.creator_id == current_user.id }
        # else
        #   data = data.sort_by { |record| record.coop_member.coop_branch.name.downcase || '' }
        end

      end

      iterator = is_group_remit ? data.batches : data

      iterator.each_with_index do |record, index|
        branch = record.coop_member&.coop_branch&.name
        last_name = record.last_name.nil? ? record.coop_member.member.last_name : record.last_name
        first_name = record.first_name.nil? ? record.coop_member.member.first_name : record.first_name
        middle_name = record.middle_name.nil? ? record.coop_member.member.middle_name : record.middle_name
        cov = LoanInsuranceBatchPresenter.new(record)

        # if record.group_remit.is_old_process?
        #   if record.adjusted_prem > 0
        #     gross = cov.adjusted_premium
        #   elsif record.system_premium > 0
        #     gross = cov.system_premium
        #   else
        #     gross = cov.premium
        #   end
        # else
        #   if record.adjusted_prem > 0
        #     gross = cov.adjusted_premium
        #   elsif record.system_premium > 0
        #     gross = cov.system_premium
        #   else
        #     gross = cov.premium
        #   end
        # end

        # gross = gross

        gross = if record.adjusted_prem > 0
                  cov.adjusted_premium
                elsif record.system_premium > 0
                  cov.system_premium
                else
                  cov.premium
                end

        gross = gross.to_s.delete(',').to_d


        # <%= content_tag :small, "Correct unused: #{cov.system_unused}" %>
        # <% if batch.adjusted_unuse > 0 %>
        #   <%= content_tag :small, "#{cov.adjusted_unused}", class: "text-danger" %>
        # <% end %>


        # # record.group_remit.is_old_process? ? cov.premium : cov.system_premium
        unuse = if record.adjusted_unuse.to_d > 0
                      cov.adjusted_unuse
                    elsif record.system_unused.to_d > 0
                      cov.system_unused
                    else
                      cov.unused
                    end

        unuse = unuse.to_s.delete(',').to_d
        
        if record.group_remit.is_old_process? && record.under_payment?
          coop_sf = record.send(:calculate_service_fee, record.rate.coop_sf, record.system_premium)
        else
          coop_sf = record.adjusted_coop_sf > 0 ? cov.adjusted_coop_sf : cov.coop_sf_amount
        end
        coop_sf = coop_sf.to_s.delete(',').to_d
        # coop_sf = coop_sf

        excess = record.excess.present? ? cov.excess : 0
        unuse = (unuse.to_d - excess.to_d) > 0 ? (unuse.to_d - excess.to_d) : 0
        total_unused += unuse

        net = if record.adjusted_premium_due.to_d > 0
                cov.adjusted_net_premium
              else
                cov.net_premium
              end

        total_gross += gross.to_d
        total_net += net.to_d
        total_coop_sf += coop_sf.to_d

        csv << [
          index + 1,
          branch,
          last_name,
          first_name,
          middle_name,
          record.coop_member.member.suffix,
          record.birthdate,
          record.age,
          record.coop_member.member.gender,
          to_curr(record&.loan_amount),
          record&.loan&.name,
          view_context.month_day_year(record.effectivity_date),
          view_context.month_day_year(record.expiry_date),
          record.terms,
          view_context.batch_status_report(record.status),
          to_curr(gross),
          unusable ? to_curr(unuse) : '-',
          to_curr(coop_sf),
          to_curr(net)
        ]
      end

      empty_columns_count = ["No.", "Branch", "Last Name", "First Name", "MI", "Suffix", "Birthdate", "Age", "Gender", "Loan Amount", "Loan Type", "Effectivity", "Expiry", "Terms", "Status", "Gross Prem", unusable ? "Unuse Prem" : nil, "Coop SF", "Net Prem"].count - 5
      empty_columns = [""] * empty_columns_count

      all_cov = LoanInsuranceBatchPresenter.new(data)
      csv << empty_columns + ["TOTAL: ", all_cov.total_gross_premium, unusable ? all_cov.total_unused_premium : nil, all_cov.total_coop_service_fee, all_cov.total_net_premium]

      # binding.pry

      group_remit = data.class == LoanInsurance::GroupRemit ? data : data.first.group_remit
      pending = group_remit.batches.pending
      denied = group_remit.batches.denied

      if pending.count > 0
        csv << ['', "Pending Members: #{pending.count}"]

        pending.each_with_index do |batch, index|
          csv << [index + 1, batch.coop_member.full_name]
        end

        csv << []
      end

      if denied.count > 0
        csv << ['', "Denied Members: #{denied.count}"]

        denied.each_with_index do |batch, index|
          csv << [index + 1, batch.coop_member.full_name]
        end
      end
    end

    csv_data
  end

  def gyrt_report(data)
    # raise 'errors'
    total_net = 0
    csv_data = CSV.generate(headers: true) do |csv|
      header_row = ["No.", "Last Name", "First Name", "MI", "Suffix", "Birthdate", "Age", "Gender", "Effectivity", "Expiry", "Terms", "Status", "Insurance", "Gross Prem", "Coop SF", "Net Prem"]
      csv << header_row

      data.each_with_index do |record, index|
        last_name = record.last_name.nil? ? record.coop_member.member.last_name : record.last_name
        first_name = record.first_name.nil? ? record.coop_member.member.first_name : record.first_name
        middle_name = record.middle_name.nil? ? record.coop_member.member.middle_name : record.middle_name

        gross = record.premium.to_d
        coop_sf = record.coop_sf_amount.to_d
        net = (gross - coop_sf).round(2)

        total_net += net
        csv << [
          index + 1,
          last_name,
          first_name,
          middle_name,
          record.coop_member.member.suffix,
          record.birthdate,
          record.age,
          record.coop_member.member.gender,
          view_context.month_day_year(record.effectivity_date),
          view_context.month_day_year(record.expiry_date),
          record.terms,
          view_context.batch_status_report(record.status),
          record.insurance_status.upcase,
          gross,
          coop_sf,
          net
        ]
      end

      empty_columns_count = ["No.", "Last Name", "First Name", "MI", "Suffix", "Birthdate", "Age", "Gender", "Effectivity", "Expiry", "Terms", "Status", "Insurance", "Gross Prem", "Coop SF", "Net Prem"].count - 4
      empty_columns = [""] * empty_columns_count
      csv << empty_columns + ["TOTAL: ", data.sum(:premium), data.sum(:coop_sf_amount), total_net]
    end

    csv_data
  end

  def deficiency_report(data, type)
    csv_data = CSV.generate(headers: true) do |csv|
      if type == "no_bday"
        header_row = ["No.", "Last Name", "First Name", "Middle Name", "Birthday", "Loan Amount", "Loan Type", "Effectivity", "Expiry", "Terms", "Premium Paid"]
      else
        header_row = ["No.", "Last Name", "First Name", "Middle Name", "Birthday", "Age", "Loan Amount", "Loan Type", "Effectivity", "Expiry", "Terms", "Premium Paid", "Correct Premium", "Underpayment"]
      end
      csv << header_row

      data.each_with_index do |record, index|
        last_name = record.last_name.nil? ? record.coop_member.member.last_name : record.last_name
        first_name = record.first_name.nil? ? record.coop_member.member.first_name : record.first_name
        middle_name = record.middle_name.nil? ? record.coop_member.member.middle_name : record.middle_name
        bday = view_context.month_day_year(record.birthdate)

        premium_paid = record.premium
        correct_premium = record.system_premium
        under_payment = correct_premium - premium_paid

        if type == "no_bday"
          csv << [
            index + 1,
            last_name,
            first_name,
            middle_name,
            bday,
            record.loan_amount,
            record&.loan&.name,
            view_context.month_day_year(record.effectivity_date),
            view_context.month_day_year(record.expiry_date),
            record.terms,
            premium_paid
          ]
        else
          csv << [
            index + 1,
            last_name,
            first_name,
            middle_name,
            bday,
            record.age,
            record.loan_amount,
            record&.loan&.name,
            view_context.month_day_year(record.effectivity_date),
            view_context.month_day_year(record.expiry_date),
            record.terms,
            premium_paid,
            correct_premium,
            under_payment
          ]
        end
      end
      csv_data
    end
  end

  def und_header(csv, process_coverage)
    coop = process_coverage&.group_remit&.cooperative
    csv << ["COOPERATIVE: ", coop]
    address = coop.get_fulladdress
    csv << ["ADDRESS: ", address]
    marketing = process_coverage.group_remit.agreement.agent
    csv << ["MARKETING: ", marketing]
    plan = process_coverage.group_remit.agreement.plan.acronym
    csv << ["PLAN: ", plan]
    date_processed = view_context.month_day_year(process_coverage.process_date)
    csv << ["DATE PROCESSED: ", date_processed]
    csv << []
  end

  # def product_monitor(data)

  # end
end
