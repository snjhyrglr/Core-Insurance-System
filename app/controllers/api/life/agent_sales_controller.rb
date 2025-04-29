class Api::Life::AgentSalesController < ApplicationController
    def monthly_sales
      agent = current_user.userable

      region = session[:region]
      
      agreements = agent.agreements.joins(:cooperative, :targets)
                                    .where(agent: agent)
                                    .where(cooperatives: { geo_region_id: region })
                                    .distinct

      year = session[:selected_year].to_i

  
      # Fetch GYRT Sales (filtered by year)

      # gyrt_sales = Treasury::CashierEntry.compute_gyrt_premium(agreements)

      gyrt_sales_old_process = GroupRemit
                                        .joins(agreement: :cooperative)
                                        .left_joins(:batches)
                                        .where(agreement: agreements)
                                        .where("EXTRACT(YEAR FROM group_remits.or_date) = ?", year)
                                        .where(group_remits: { status: 4, type: 'Remittance' })
                                        .where.not(id: Treasury::CashierEntry.where(entriable_type: 'Remittance').select(:entriable_id))
                                        .group(Arel.sql("MONTH(group_remits.or_date)"))
                                        .pluck(Arel.sql("MONTH(group_remits.or_date) AS month, COALESCE(SUM(batches.premium), 0) AS total_sales"))


        lppi_sales_old_process = GroupRemit
                                      .joins(agreement: :cooperative)
                                      .left_joins(:loan_batches)
                                      .where(agreement: agreements)
                                      .where("EXTRACT(YEAR FROM group_remits.or_date) = ?", year)
                                      .where(group_remits: { status: 4, type: 'LoanInsurance::GroupRemit' })
                                      .where.not(id: Treasury::CashierEntry.where(entriable_type: 'LoanInsurance::GroupRemit').select(:entriable_id))
                                      .group(Arel.sql("MONTH(group_remits.or_date)"))
                                      .pluck(
                                        Arel.sql(
                                          "MONTH(group_remits.or_date) AS month,
                                          COALESCE(SUM(
                                            CASE
                                              WHEN loan_insurance_batches.adjusted_premium_due IS NOT NULL AND loan_insurance_batches.adjusted_premium_due > 0
                                              THEN loan_insurance_batches.adjusted_premium_due
                                              ELSE loan_insurance_batches.premium
                                            END
                                          ), 0) AS total_sales"
                                        )
                                      )                           


      gyrt_sales = Treasury::CashierEntry
                    .gyrt_payments(agreements)
                    .where("YEAR(treasury_cashier_entries.or_date) = ?", year)
                    .group(Arel.sql("MONTH(treasury_cashier_entries.or_date)"))
                    .pluck(Arel.sql("MONTH(treasury_cashier_entries.or_date) AS month, SUM(treasury_cashier_entries.amount) AS total_sales"))
  
      # Fetch LPPI Sales (filtered by year and agent agreements)
      lppi_sales = Treasury::CashierEntry
                    .lppi_payments(agreements)
                    .where("YEAR(treasury_cashier_entries.or_date) = ?", year)
                    .group(Arel.sql("MONTH(treasury_cashier_entries.or_date)"))
                    .pluck(Arel.sql("MONTH(treasury_cashier_entries.or_date) AS month, SUM(treasury_cashier_entries.amount) AS total_sales"))

   
  
      # Combine both sales into a hash
      monthly_sales = Hash.new(0) # Default to 0 if a month is missing
  
      (gyrt_sales_old_process + lppi_sales_old_process + gyrt_sales + lppi_sales).each do |row|
        month, total_sales = row
      
        # Skip if month is nil (invalid row)
        next if month.nil?
      
        # Make sure total_sales is numeric (default to 0 if nil)
        monthly_sales[month] += total_sales.to_f
      end
      
      # Format output
      formatted_sales = monthly_sales.map do |month, total_sales|
        {
          month: Date::MONTHNAMES[month], # Convert numeric month to full name
          total_sales: total_sales.to_f
        }
      end
  
      render json: formatted_sales
    end
  end
  