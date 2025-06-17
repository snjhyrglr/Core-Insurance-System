class OldProcessReceiptsDatatable < AjaxDatatablesRails::ActiveRecord
  require 'csv'
  
  def view_columns
    @view_columns ||= {
      coop_name: {source: 'Cooperative.name', cond: :like},
      remit_name: { source: "GroupRemit.name", cond: :like },
      invoice: { source: "GroupRemit.official_receipt", cond: :eq },
      premium: { source: "premium", searchable: false, orderable: true },
      agent_commission: {source: "agent_commission", searchable: false, orderable: true},
      or_date: {source: "GroupRemit.or_date", cond: :eq}    
    }
  end

  def data
    records.map do |record|
      {
        coop_name: record.cooperative.name,
        remit_name: record.name,
        invoice: record.official_receipt,
        premium: ActionController::Base.helpers.number_to_currency(
          record.attributes['premium'], unit: "₱", precision: 2, delimiter: ","
        ),
        agent_commission: ActionController::Base.helpers.number_to_currency(
          record.attributes['agent_commission'], unit: "₱", precision: 2, delimiter: ","
        ),        
        or_date: record.or_date      
      }
    end
  end

  def to_csv
    CSV.generate(headers: true) do |csv|
      csv << %w[Remit_Name Invoice Premium Agent_Commission OR_Date]
  
      get_raw_records.each do |record|
        csv << [
          record.name,
          record.official_receipt,
          record.attributes['premium'],
          record.attributes['agent_commission'],
          record.or_date
        ]
      end
    end
  end
  

  def get_raw_records
    agent = options[:current_user].userable

    target_region = Target.where(agent: agent).pluck(:geo_region_id).uniq
    region = options[:session][:region] || target_region.first

    agreements = agent.agreements
                      .joins(:cooperative, :targets)
                      .where(agent: agent)
                      .where(cooperatives: { geo_region_id: region })
                      .distinct

    selected_year = options[:session][:selected_year].to_i

    GroupRemit
      .joins(agreement: :cooperative)
      .left_joins(:loan_batches)
      .left_joins(batch_group_remits: :batch)
      .where(agreements: agreements)
      .where("EXTRACT(YEAR FROM group_remits.or_date) = ?", selected_year)
      .where(status: 4)
      .group("group_remits.id")
      .select(
        "group_remits.*",
        "CASE
          WHEN group_remits.type = 'LoanInsurance::GroupRemit' THEN
            SUM(
              CASE
                WHEN loan_insurance_batches.adjusted_prem IS NOT NULL 
                  AND loan_insurance_batches.adjusted_prem > 0
                THEN loan_insurance_batches.adjusted_prem
                ELSE loan_insurance_batches.premium
              END
            )
          WHEN group_remits.type = 'Remittance' THEN
            COALESCE(SUM(batches.premium), 0)
          ELSE 0
        END AS premium",

        "CASE
        WHEN group_remits.type = 'LoanInsurance::GroupRemit' THEN
          COALESCE(SUM(loan_insurance_batches.agent_sf_amount), 0)
        WHEN group_remits.type = 'Remittance' THEN
          COALESCE(SUM(batches.agent_sf_amount), 0)
        ELSE 0
      END AS agent_commission"
      )
  end

  private

def format_currency(amount)
  ActionController::Base.helpers.number_to_currency(amount, unit: "₱", precision: 2, delimiter: ",")
end

end
