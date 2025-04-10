class GroupRemitDatatable < AjaxDatatablesRails::ActiveRecord

  def view_columns
    @view_columns ||= {
      name: { source: "GroupRemit.name", cond: :like },
      cooperative_name: { source: "Cooperative.name", cond: :like },
      premium: { source: "premium", cond: :eq, formatter: ->(value) { value.to_f } }, # Ensure numeric type
      status: { source: "GroupRemit.status", cond: :eq },
      member_count: { source: "member_count", cond: :eq, formatter: ->(value) {value.to_i} },
      processed_at: { source: "GroupRemit.created_at", cond: :date_range }
    }
  end
  
  
  def data
    records.map do |record|
      {
        name: record.name,
        cooperative_name: record.agreement.cooperative.name,
        premium: calculate_premium(record), # Compute premium instead of fetching total_premium
        status: record.status.humanize,
        member_count: record.batches.count,
        processed_at: record.created_at.strftime("%B %d, %Y")
      }
    end
  end

  def get_raw_records
    agent = options[:current_user].userable

    target_region = Target.where(agent: agent).pluck(:geo_region_id).uniq
      
    region = options[:session][:region] || target_region.first

    agreements = agent.agreements.joins(:cooperative, :targets)
                      .where(agent: agent)
                      .where(cooperatives: { geo_region_id: region })
                      .distinct
  
    paid_remit_ids = Treasury::CashierEntry.gyrt_payments(agreements).pluck(:entriable_id)
  
    base_scope = GroupRemit
                .joins(agreement: :cooperative)
                .left_joins(:batches)
                .where(agreement: agreements)
                .where("YEAR(group_remits.created_at) = ?", 2025)
                .where.not(status: "paid")
                .or(GroupRemit.where(id: paid_remit_ids, agreement: agreements))
                .select(
                  "group_remits.*",
                  "COUNT(DISTINCT batches.id) AS member_count",
                  "COALESCE(SUM(batches.premium), 0) AS premium"  # Sum up premiums, ensuring NULL values become 0
                )
                .group("group_remits.id") # Group results by GroupRemit ID to allow aggregates
  
  # Status Filter
  if params[:status].present?
    base_scope = base_scope.where(status: params[:status])
  end


    # Date Range Filter
    if params[:start_date].present? && params[:end_date].present?
        start_date = Date.parse(params[:start_date]) rescue nil
        end_date = Date.parse(params[:end_date]) rescue nil

        if start_date && end_date
          base_scope = base_scope.where(group_remits: { created_at: start_date.beginning_of_day..end_date.end_of_day })
        end
    end                  
    

    # Search Filter
    if params[:search].present? && params[:search][:value].present?
      search_value = "%#{params[:search][:value]}%"
  
      base_scope = base_scope.where(
        "group_remits.name LIKE :search OR 
         cooperatives.name LIKE :search OR 
         group_remits.status LIKE :search",
        search: search_value
      )
    end
  
    base_scope.remittances
  end
  

  private

  def calculate_premium(record)
          # If the remit is paid, fetch the total payment recorded in Treasury
    if record.status == "paid"
      Treasury::CashierEntry.joins(:payment_receipts)
        .where(entriable_id: record.id)
        .sum("payment_receipts.amount") || 0
    else
      record.batches.sum(:premium) || 0 # Raw sum of premiums
    end
  end
end